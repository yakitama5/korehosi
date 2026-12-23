const ERROR_CODE = Object.freeze({
  NOT_AUTH: 'not-auth',
  INVALID_PARAM: 'invalid-param',
  NOT_OWNER: 'not-owner',
});

/**
 * @param {*} value possible array
 * @return {string[]} strings in the value that can be used as a document ID
 */
function documentIds(value) {
  return Array.isArray(value) ?
    value.filter((item) =>
      typeof item === 'string' && item.length > 0 && !item.includes('/')) : [];
}

/**
 * Removes a group from its members and archives it in one transaction.
 * The group subcollections are removed afterwards by the delete trigger.
 * @param {Object} dependencies handler dependencies
 * @return {Function} callable request handler
 */
function createDeleteGroupHandler({db, fieldValue}) {
  return async (request) => {
    const uid = request && request.auth && request.auth.uid;
    if (typeof uid !== 'string' || uid.length === 0) {
      return {errorCode: ERROR_CODE.NOT_AUTH};
    }

    const groupId = request.data && request.data.groupId;
    if (typeof groupId !== 'string' || groupId.length === 0 ||
      groupId.includes('/')) {
      return {errorCode: ERROR_CODE.INVALID_PARAM};
    }

    const groupRef = db.collection('groups').doc(groupId);
    const deletedGroupRef = db.collection('_dgroups').doc(groupId);
    return db.runTransaction(async (transaction) => {
      const group = await transaction.get(groupRef);
      // Already deleted, for example by a retried request.
      if (!group.exists) {
        return {};
      }
      const data = group.data();
      if (data.ownerUid !== uid) {
        return {errorCode: ERROR_CODE.NOT_OWNER};
      }

      const memberUids = new Set(
        documentIds([...documentIds(data.joinUids), data.ownerUid]),
      );
      const users = await Promise.all([...memberUids].map((memberUid) =>
        transaction.get(db.collection('users').doc(memberUid))));
      for (const user of users) {
        if (user.exists) {
          transaction.update(user.ref, {
            joinGroupIds: fieldValue.arrayRemove(groupId),
          });
        }
      }
      transaction.set(deletedGroupRef, {
        ...data,
        updatedAt: fieldValue.serverTimestamp(),
      });
      transaction.delete(groupRef);
      return {};
    });
  };
}

/**
 * Cleans up after a group deletion. Previously distributed apps delete the
 * group document directly, so memberships are repaired here. Running it again
 * is harmless.
 * @param {Object} dependencies handler dependencies
 * @return {Function} Firestore event handler
 */
function createGroupDeletedHandler({db, fieldValue, logger}) {
  return async (event) => {
    const groupId = event.params.groupId;
    try {
      const membersQuery = db.collection('users')
        .where('joinGroupIds', 'array-contains', groupId);
      await db.runTransaction(async (transaction) => {
        const members = await transaction.get(membersQuery);
        for (const member of members.docs) {
          transaction.update(member.ref, {
            joinGroupIds: fieldValue.arrayRemove(groupId),
          });
        }
      });
      await db.recursiveDelete(db.collection('groups').doc(groupId));
      logger.log('Recursive deleted.');
    } catch (cleanupError) {
      logger.error('Error cleaning up a deleted group:', cleanupError);
      // Rethrow so that the platform retries the event.
      throw cleanupError;
    }
  };
}

module.exports = {
  ERROR_CODE,
  createDeleteGroupHandler,
  createGroupDeletedHandler,
};
