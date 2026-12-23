/**
 * @param {Array} source source values
 * @param {Array} target values to exclude
 * @return {Array} values unique to source
 */
function difference(source = [], target = []) {
  const targetValues = new Set(target);
  return source.filter((value) => !targetValues.has(value));
}

/**
 * @param {Object|null} user user data
 * @return {string[]} safely read group IDs
 */
function groupIds(user) {
  return user && Array.isArray(user.joinGroupIds) ? user.joinGroupIds : [];
}

/**
 * Converts trigger timestamps and Firestore Timestamps to milliseconds.
 * @param {*} value timestamp-like value
 * @return {number|null} epoch milliseconds
 */
function timestampMillis(value) {
  if (value && typeof value.toMillis === 'function') return value.toMillis();
  if (value instanceof Date) return value.getTime();
  const milliseconds = Date.parse(value);
  return Number.isFinite(milliseconds) ? milliseconds : null;
}

/**
 * Checks the fields copied to participants. The name length is not checked so
 * that historical data still produces a participant.
 * @param {Object} data user data
 * @param {string} userId document ID
 * @return {string[]} names of the invalid fields
 */
function invalidFields(data, userId) {
  const isTimestamp = (value) =>
    Boolean(value) && typeof value.toMillis === 'function';
  return Object.entries({
    id: data.id === userId,
    ageGroup: data.ageGroup === 'child' || data.ageGroup === 'adult',
    name: data.name == null || typeof data.name === 'string',
    createdAt: isTimestamp(data.createdAt),
    updatedAt: isTimestamp(data.updatedAt),
  }).filter(([, valid]) => !valid).map(([field]) => field);
}

/**
 * Members of a group can read participants, so only listed fields are copied.
 * @param {Object} data validated user data
 * @return {Object} participant fields
 */
function participantData({id, ageGroup, name, createdAt, updatedAt}) {
  return {id, ageGroup, name: name == null ? null : name, createdAt, updatedAt};
}

/**
 * Returns the source commit time used to reject out-of-order events.
 * @param {Object} event Firestore trigger event
 * @return {Date} source commit time
 */
function sourceUpdateTime(event) {
  const timestamp = event.time || event.data.after.updateTime ||
    event.data.before.updateTime;
  const milliseconds = timestampMillis(timestamp);
  if (milliseconds == null) {
    throw new Error('User sync event is missing a valid source timestamp');
  }
  return new Date(milliseconds);
}

/**
 * @param {Object} dependencies handler dependencies
 * @return {Function} Firestore event handler
 */
function createUserSyncHandler({db, logger}) {
  const groupRef = (groupId) => db.collection('groups').doc(groupId);

  return async (event) => {
    const beforeExists = event.data.before.exists;
    const afterExists = event.data.after.exists;
    const before = beforeExists ? event.data.before.data() : null;
    const after = afterExists ? event.data.after.data() : null;
    const userId = event.params.userId;
    const sourceUpdatedAt = sourceUpdateTime(event);
    const removedGroupIds = difference(groupIds(before), groupIds(after));
    const currentGroupIds = groupIds(after);

    const syncParticipant = async (id, data) => {
      const group = groupRef(id);
      const participant = group.collection('participants').doc(userId);
      // The separate state document is a tombstone that retains ordering after
      // a participant is deleted, preventing an older event from recreating it.
      const state = group.collection('participantSyncStates').doc(userId);
      return db.runTransaction(async (transaction) => {
        const [groupSnapshot, currentState] = await Promise.all([
          transaction.get(group),
          transaction.get(state),
        ]);
        // Writing below a deleted group would leave orphaned documents.
        if (!groupSnapshot.exists) {
          return false;
        }
        // A user document alone must not grant a place in a group.
        const {joinUids} = groupSnapshot.data();
        if (data != null &&
            !(Array.isArray(joinUids) && joinUids.includes(userId))) {
          return false;
        }
        const previousMillis = currentState.exists ?
          timestampMillis(currentState.data().sourceUpdatedAt) : null;
        if (previousMillis != null &&
            previousMillis >= sourceUpdatedAt.getTime()) {
          return false;
        }

        transaction.set(state, {sourceUpdatedAt});
        if (data == null) {
          transaction.delete(participant);
        } else {
          transaction.set(participant, {...data, sourceUpdatedAt});
        }
        return true;
      });
    };

    const deletes = removedGroupIds.map((id) => syncParticipant(id, null));
    const invalid = after ? invalidFields(after, userId) : [];
    if (invalid.length > 0) {
      // Log field names only; the values are personal data.
      logger.warn(
        `Skip participant sync of ${userId}: invalid ${invalid.join(', ')}`);
    }
    const participant = after && invalid.length === 0 ?
      participantData(after) : null;
    const writes = participant ?
      currentGroupIds.map((id) => syncParticipant(id, participant)) : [];
    logger.log(`Sync user ${userId} to ${writes.length} groups`);
    await Promise.all([...deletes, ...writes]);
  };
}

module.exports = {
  createUserSyncHandler,
  difference,
  sourceUpdateTime,
  timestampMillis,
};
