const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {
  arrayUnion,
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  query,
  runTransaction,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
} = require('firebase/firestore');
const {
  ref,
  uploadString,
} = require('firebase/storage');

const projectId = process.env.GCLOUD_PROJECT || 'demo-korehosi';
const groupId = 'family';
const memberId = 'member';
const adultId = 'adult';
const childId = 'child';
const outsiderId = 'outsider';
const rootPath = path.resolve(__dirname, '..', '..');

let testEnv;

const memberFirestore = () =>
  testEnv.authenticatedContext(memberId).firestore();
const adultFirestore = () =>
  testEnv.authenticatedContext(adultId).firestore();
const childFirestore = () =>
  testEnv.authenticatedContext(childId).firestore();
const outsiderFirestore = () =>
  testEnv.authenticatedContext(outsiderId).firestore();

describe('Firebase security rules', () => {
  before(async () => {
    testEnv = await initializeTestEnvironment({
      projectId,
      firestore: {
        rules: fs.readFileSync(
          path.join(rootPath, 'firestore.rules'),
          'utf8',
        ),
      },
      storage: {
        rules: fs.readFileSync(path.join(rootPath, 'storage.rules'), 'utf8'),
      },
    });
  });

  after(async () => {
    await testEnv.cleanup();
  });

  beforeEach(async () => {
    await testEnv.clearFirestore();
    await testEnv.clearStorage();
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'groups', groupId), {
        id: groupId,
        name: 'Family',
        ownerUid: memberId,
        joinUids: [memberId, adultId, childId],
        premium: false,
        itemCount: 0,
      });
      await setDoc(
        doc(
          context.firestore(),
          'groups',
          groupId,
          'participants',
          memberId,
        ),
        {id: memberId, ageGroup: 'adult'},
      );
      await setDoc(
        doc(
          context.firestore(),
          'groups',
          groupId,
          'participants',
          adultId,
        ),
        {id: adultId, ageGroup: 'adult'},
      );
      await setDoc(
        doc(
          context.firestore(),
          'groups',
          groupId,
          'participants',
          childId,
        ),
        {id: childId, ageGroup: 'child'},
      );
    });
  });

  const seedProfile = (userId, data) =>
    testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'users', userId), {
        id: userId,
        ...data,
      });
    });

  // The shape which the previous and current apps send during onboarding.
  const onboard = ({
    userId = 'newcomer',
    gid = 'new-group',
    user = {},
    group = {},
  } = {}) => {
    const db = testEnv.authenticatedContext(userId).firestore();
    return runTransaction(db, async (transaction) => {
      transaction.set(doc(db, 'users', userId), {
        id: userId,
        ageGroup: 'adult',
        name: null,
        joinGroupIds: [gid],
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
        ...user,
      });
      transaction.set(doc(db, 'groups', gid), {
        id: gid,
        name: 'New family',
        joinUids: [userId],
        ownerUid: userId,
        itemCount: null,
        premium: false,
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
        ...group,
      });
    });
  };

  it('allows onboarding with the first group', async () => {
    await assertSucceeds(onboard());
    await assertSucceeds(onboard({
      userId: 'longest',
      gid: 'longest-group',
      user: {ageGroup: 'child', name: '😀'.repeat(30)},
    }));
  });

  it('rejects invalid onboarding data', async () => {
    const invalidUsers = [
      {name: 'a'.repeat(31)},
      {name: 1},
      {unknown: true},
      {id: outsiderId},
      {ageGroup: 'parent'},
      {createdAt: new Date(0)},
      {updatedAt: new Date(0)},
      {joinGroupIds: []},
      {joinGroupIds: [1]},
      {joinGroupIds: 'new-group'},
      {joinGroupIds: ['new-group', 'new-group']},
      {joinGroupIds: ['new-group', 'other']},
      {joinGroupIds: ['not-created']},
      {joinGroupIds: [groupId]},
    ];
    for (const user of invalidUsers) {
      await assertFails(onboard({user}));
    }
    await assertFails(setDoc(doc(outsiderFirestore(), 'users', outsiderId), {
      id: outsiderId,
      ageGroup: 'adult',
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    }));
  });

  it('rejects self-granted premium and adding others on creation', async () => {
    await assertFails(onboard({group: {premium: true}}));
    await assertFails(onboard({group: {joinUids: ['newcomer', memberId]}}));
    await assertFails(setDoc(doc(memberFirestore(), 'groups', 'premium'), {
      id: 'premium',
      name: 'Premium',
      ownerUid: memberId,
      joinUids: [memberId],
      premium: true,
    }));
  });

  it('rejects a forged item count on creation', async () => {
    for (const itemCount of [-1000, 1, '0']) {
      await assertFails(onboard({group: {itemCount}}));
    }
  });

  it('limits the group name on creation like on renaming', async () => {
    for (const name of ['', 'x'.repeat(41), '😀'.repeat(41), 123, null]) {
      await assertFails(onboard({group: {name}}));
    }
    await assertSucceeds(onboard({group: {name: '😀'.repeat(40)}}));
  });

  it('keeps a group with an existing too long name usable', async () => {
    const group = doc(adultFirestore(), 'groups', groupId);
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await updateDoc(
        doc(context.firestore(), 'groups', groupId),
        {name: 'x'.repeat(50)},
      );
    });

    await assertSucceeds(updateDoc(group, {
      name: 'x'.repeat(50),
      updatedAt: serverTimestamp(),
    }));
    await assertFails(updateDoc(group, {name: 'x'.repeat(49)}));
    await assertSucceeds(updateDoc(group, {joinUids: [memberId, childId]}));
    await assertSucceeds(
      updateDoc(doc(memberFirestore(), 'groups', groupId), {name: 'Short'}),
    );
  });

  // The shape which the previous and current apps send to add a group.
  const addGroups = (gids, {userId = memberId, create = gids} = {}) => {
    const db = testEnv.authenticatedContext(userId).firestore();
    return runTransaction(db, async (transaction) => {
      for (const gid of create) {
        transaction.set(doc(db, 'groups', gid), {
          id: gid,
          name: 'Another',
          joinUids: [userId],
          ownerUid: userId,
          itemCount: 0,
          premium: false,
          createdAt: serverTimestamp(),
          updatedAt: serverTimestamp(),
        });
      }
      transaction.update(doc(db, 'users', userId), {
        joinGroupIds: arrayUnion(...gids),
      });
    });
  };

  it('allows adding one newly created own group', async () => {
    await seedProfile(memberId, {ageGroup: 'adult', joinGroupIds: [groupId]});

    await assertSucceeds(addGroups(['second']));

    const user = await getDoc(doc(memberFirestore(), 'users', memberId));
    assert.deepEqual(user.data().joinGroupIds, [groupId, 'second']);
  });

  it('rejects adding any other group to own membership list', async () => {
    await seedProfile(memberId, {ageGroup: 'adult', joinGroupIds: []});
    await seedProfile(outsiderId, {ageGroup: 'adult', joinGroupIds: []});

    // An existing own group, a group owned by someone else, and an unknown ID.
    await assertFails(addGroups([groupId], {create: []}));
    await assertFails(
      addGroups([groupId], {userId: outsiderId, create: []}));
    await assertFails(addGroups(['unknown'], {create: []}));
    // Only one group per write, even when both are newly created.
    await assertFails(addGroups(['first', 'second']));
    // A new group does not allow another ID to come along.
    await assertFails(
      addGroups(['third', groupId], {create: ['third']}));
  });

  it('allows users to access only their own profile', async () => {
    await seedProfile(memberId, {
      ageGroup: 'adult',
      name: 'Member',
      joinGroupIds: [groupId, 'other'],
    });
    const ownProfile = doc(memberFirestore(), 'users', memberId);
    const otherProfile = doc(memberFirestore(), 'users', outsiderId);

    await assertSucceeds(getDoc(ownProfile));
    await assertFails(getDoc(otherProfile));
    await assertSucceeds(updateDoc(ownProfile, {name: 'New name'}));
    await assertFails(updateDoc(ownProfile, {name: 'a'.repeat(31)}));
    await assertFails(updateDoc(ownProfile, {name: 1}));
    await assertFails(updateDoc(ownProfile, {updatedAt: new Date(0)}));
    await assertFails(updateDoc(ownProfile, {unknown: true}));
    await assertFails(updateDoc(ownProfile, {ageGroup: 'child'}));
    await assertFails(updateDoc(ownProfile, {id: outsiderId}));
    await assertFails(
      updateDoc(ownProfile, {joinGroupIds: [groupId, groupId]}));
    await assertFails(
      updateDoc(ownProfile, {joinGroupIds: ['other', groupId]}));
    // Leaving does not send updatedAt.
    await assertSucceeds(updateDoc(ownProfile, {joinGroupIds: [groupId]}));
    await assertFails(
      updateDoc(ownProfile, {joinGroupIds: [groupId, outsiderId]}),
    );
  });

  it('allows the profile update payload without changing age group', async () => {
    await seedProfile(adultId, {
      ageGroup: 'adult',
      name: 'Before',
      joinGroupIds: [groupId],
    });
    const profile = doc(adultFirestore(), 'users', adultId);

    // Previous apps overwrite the whole document with a new updatedAt.
    await assertSucceeds(
      setDoc(profile, {
        id: adultId,
        ageGroup: 'adult',
        name: 'After',
        joinGroupIds: [groupId],
        updatedAt: serverTimestamp(),
      }),
    );

    const updatedProfile = await assertSucceeds(getDoc(profile));
    assert.equal(updatedProfile.data().name, 'After');
    assert.equal(updatedProfile.data().ageGroup, 'adult');
  });

  it('prevents a child from granting themselves adult access', async () => {
    await seedProfile(childId, {ageGroup: 'child'});
    const childProfile = doc(childFirestore(), 'users', childId);
    const deletedChildProfile = doc(
      childFirestore(),
      '_dusers',
      childId,
    );

    await assertFails(updateDoc(childProfile, {ageGroup: 'adult'}));
    await assertFails(deleteDoc(childProfile));
    await assertFails(
      setDoc(deletedChildProfile, {id: childId, ageGroup: 'adult'}),
    );
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await deleteDoc(doc(context.firestore(), 'users', childId));
      await setDoc(doc(context.firestore(), '_dusers', childId), {
        id: childId,
        ageGroup: 'child',
      });
    });
    await assertFails(onboard({userId: childId}));
  });

  // The app has to unregister its token before signing out.
  it('allows only the signed-in owner to remove a push token', async () => {
    const tokenOf = (db) => doc(db, 'users', memberId, 'fcmTokens', 'device');
    const own = tokenOf(memberFirestore());

    await assertSucceeds(setDoc(own, {token: 'device'}));
    await assertFails(deleteDoc(tokenOf(adultFirestore())));
    await assertFails(
      deleteDoc(tokenOf(testEnv.unauthenticatedContext().firestore())),
    );
    await assertSucceeds(deleteDoc(own));
  });

  it('allows only valid self-owned wish reminder settings', async () => {
    const ownSettings = doc(
      memberFirestore(),
      'users',
      memberId,
      'notificationSettings',
      'wishReminder',
    );
    const otherSettings = doc(
      outsiderFirestore(),
      'users',
      memberId,
      'notificationSettings',
      'wishReminder',
    );
    const validSettings = {
      enabled: true,
      offsetDays: [0, 1, 7],
      audience: 'adult',
      timeZone: 'Asia/Tokyo',
      updatedAt: serverTimestamp(),
    };

    await assertSucceeds(setDoc(ownSettings, validSettings));
    await assertSucceeds(getDoc(ownSettings));
    await assertFails(getDoc(otherSettings));
    await assertFails(setDoc(otherSettings, validSettings));
    await assertFails(
      setDoc(ownSettings, {...validSettings, offsetDays: [2]}),
    );
    await assertFails(
      setDoc(ownSettings, {...validSettings, audience: 'child'}),
    );
    await assertFails(
      setDoc(ownSettings, {
        ...validSettings,
        offsetDays: [],
      }),
    );
  });

  it('allows group members and rejects outsiders', async () => {
    const memberGroup = doc(memberFirestore(), 'groups', groupId);
    const outsiderGroup = doc(outsiderFirestore(), 'groups', groupId);
    const memberItem = doc(memberGroup, 'items', 'item');
    const childItem = doc(
      childFirestore(),
      'groups',
      groupId,
      'items',
      'child-item',
    );
    const outsiderItem = doc(outsiderGroup, 'items', 'item');

    await assertSucceeds(getDoc(memberGroup));
    await assertSucceeds(setDoc(memberItem, {id: 'item', name: 'Gift'}));
    await assertSucceeds(updateDoc(memberItem, {name: 'New gift'}));
    await assertSucceeds(deleteDoc(memberItem));
    await assertSucceeds(setDoc(childItem, {id: 'child-item', name: 'Gift'}));
    await assertSucceeds(deleteDoc(childItem));
    await assertFails(getDoc(outsiderGroup));
    await assertFails(setDoc(outsiderItem, {id: 'item'}));
  });

  it('allows only adults to access purchase details', async () => {
    const adultPurchase = doc(
      adultFirestore(),
      'groups',
      groupId,
      'purchases',
      'gift',
    );
    const childPurchase = doc(
      childFirestore(),
      'groups',
      groupId,
      'purchases',
      'gift',
    );
    const outsiderPurchase = doc(
      outsiderFirestore(),
      'groups',
      groupId,
      'purchases',
      'gift',
    );
    const purchase = {
      id: 'gift',
      price: 3000,
      buyerName: 'Parent',
      surprise: true,
      memo: 'Keep this secret',
      uid: adultId,
    };

    await assertSucceeds(setDoc(adultPurchase, purchase));
    await assertSucceeds(getDoc(adultPurchase));
    await assertSucceeds(updateDoc(adultPurchase, {price: 3500}));
    await assertFails(getDoc(childPurchase));
    await assertFails(setDoc(childPurchase, purchase));
    await assertFails(updateDoc(childPurchase, {price: 1}));
    await assertFails(deleteDoc(childPurchase));
    await assertFails(getDoc(outsiderPurchase));
    await assertFails(setDoc(outsiderPurchase, purchase));
    await assertSucceeds(deleteDoc(adultPurchase));
  });

  it('lets only the reserving adult edit or release a purchase', async () => {
    const purchaseOf = (db) => doc(db, 'groups', groupId, 'purchases', 'gift');
    const reserved = purchaseOf(adultFirestore());
    const other = purchaseOf(memberFirestore());
    const child = purchaseOf(childFirestore());
    const data = (uid, price = 1) => ({id: 'gift', uid, price});

    await assertFails(setDoc(reserved, data(memberId)));
    await assertFails(setDoc(child, data(childId)));
    await assertSucceeds(setDoc(reserved, data(adultId)));

    await assertSucceeds(getDoc(reserved));
    await assertSucceeds(getDoc(other));
    await assertFails(getDoc(child));

    await assertSucceeds(updateDoc(reserved, {price: 2}));
    await assertFails(updateDoc(reserved, {uid: memberId}));
    await assertFails(updateDoc(other, {price: 3}));
    await assertFails(updateDoc(other, {uid: memberId}));
    // Previous apps overwrite the whole document with their own user ID.
    await assertFails(setDoc(other, data(memberId, 3)));
    await assertFails(updateDoc(child, {price: 3}));

    await assertFails(deleteDoc(other));
    await assertFails(deleteDoc(child));
    await assertSucceeds(deleteDoc(reserved));
    // Releasing a missing purchase stays harmless.
    await assertSucceeds(deleteDoc(other));
    await assertFails(deleteDoc(child));
  });

  it('protects archived purchase details from children', async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      for (const collection of ['_cpurchases', '_dpurchases']) {
        await setDoc(
          doc(context.firestore(), 'groups', groupId, collection, 'gift'),
          {id: 'gift', price: 3000, surprise: true},
        );
      }
    });

    for (const collection of ['_cpurchases', '_dpurchases']) {
      await assertSucceeds(
        getDoc(doc(adultFirestore(), 'groups', groupId, collection, 'gift')),
      );
      await assertFails(
        getDoc(doc(childFirestore(), 'groups', groupId, collection, 'gift')),
      );
      await assertFails(
        getDoc(
          doc(outsiderFirestore(), 'groups', groupId, collection, 'gift'),
        ),
      );
    }
  });

  it('allows renaming after the item count has changed', async () => {
    const group = doc(adultFirestore(), 'groups', groupId);
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await updateDoc(
        doc(context.firestore(), 'groups', groupId),
        {itemCount: 3},
      );
    });

    await assertSucceeds(updateDoc(
      group,
      {name: 'Renamed', updatedAt: serverTimestamp()},
    ));
  });

  it(
    'allows group name updates while protecting privileged fields',
    async () => {
      const group = doc(adultFirestore(), 'groups', groupId);

      await assertSucceeds(updateDoc(group, {name: 'New family name'}));
      await assertFails(updateDoc(group, {name: ''}));
      await assertFails(updateDoc(group, {name: 123}));
      // The limit is groupConfig.maxNameLength, counted by code points.
      await assertSucceeds(updateDoc(group, {name: 'x'.repeat(40)}));
      await assertFails(updateDoc(group, {name: 'x'.repeat(41)}));
      await assertSucceeds(updateDoc(group, {name: '😀'.repeat(40)}));
      await assertFails(updateDoc(group, {name: '😀'.repeat(41)}));
      await assertSucceeds(
        setDoc(group, {
          id: groupId,
          name: 'Set family name',
          ownerUid: memberId,
          joinUids: [memberId, adultId, childId],
          premium: false,
          itemCount: 0,
          updatedAt: new Date(),
        }),
      );
      await assertFails(updateDoc(group, {ownerUid: adultId}));
      await assertFails(updateDoc(group, {premium: true}));
      await assertFails(updateDoc(group, {itemCount: 999}));
      await assertFails(
        updateDoc(group, {joinUids: [memberId, adultId, childId, outsiderId]}),
      );
      await assertFails(
        updateDoc(group, {joinUids: [memberId, adultId]}),
      );
    },
  );

  it('allows the owner to delete a group as previous apps do', async () => {
    const db = memberFirestore();
    await assertFails(deleteDoc(doc(db, 'groups', groupId)));
    await assertSucceeds(runTransaction(db, async (transaction) => {
      const groupRef = doc(db, 'groups', groupId);
      const group = await transaction.get(groupRef);
      transaction.delete(groupRef).set(doc(db, '_dgroups', groupId), {
        ...group.data(),
        updatedAt: serverTimestamp(),
      });
    }));
  });

  it('rejects archiving a group that is not being deleted', async () => {
    const archive = (uid) => ({
      id: groupId,
      ownerUid: uid,
      joinUids: [uid],
    });
    await assertFails(setDoc(
      doc(outsiderFirestore(), '_dgroups', groupId), archive(outsiderId)));
    await assertFails(setDoc(
      doc(adultFirestore(), '_dgroups', groupId), archive(adultId)));
    await assertFails(setDoc(
      doc(memberFirestore(), '_dgroups', groupId), archive(memberId)));
    await assertFails(setDoc(
      doc(outsiderFirestore(), '_dgroups', 'unknown'), archive(outsiderId)));
  });

  it('rejects reusing the ID of a deleted group', async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), '_dgroups', 'deleted'), {
        id: 'deleted',
        joinUids: [memberId],
      });
    });
    await assertFails(setDoc(doc(outsiderFirestore(), 'groups', 'deleted'), {
      id: 'deleted',
      name: 'Reused',
      ownerUid: outsiderId,
      joinUids: [outsiderId],
      premium: false,
    }));
  });

  it('allows only a non-owner member to remove themselves', async () => {
    const adultGroup = doc(adultFirestore(), 'groups', groupId);
    const ownerGroup = doc(memberFirestore(), 'groups', groupId);

    await assertFails(
      updateDoc(ownerGroup, {joinUids: [adultId, childId]}),
    );
    await assertFails(
      updateDoc(adultGroup, {joinUids: [memberId, memberId]}),
    );
    await assertSucceeds(
      updateDoc(adultGroup, {joinUids: [memberId, childId]}),
    );
  });

  const shareLinkData = (id, overrides = {}) => ({
    id,
    groupId,
    validDays: 3,
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    ...overrides,
  });

  const createShareLink = (firestore, id, overrides = {}) =>
    setDoc(doc(firestore, 'shareLinks', id), shareLinkData(id, overrides));

  const seedShareLink = () => testEnv.withSecurityRulesDisabled(
    (context) => createShareLink(context.firestore(), 'invite'),
  );

  it(
    'allows signed-in users to resolve links but only members create them',
    async () => {
      await assertSucceeds(createShareLink(memberFirestore(), 'invite'));
      await assertSucceeds(
        getDoc(doc(outsiderFirestore(), 'shareLinks', 'invite')),
      );
      await assertFails(createShareLink(outsiderFirestore(), 'invalid'));
      await assertFails(createShareLink(
        testEnv.unauthenticatedContext().firestore(),
        'anonymous',
      ));
    },
  );

  it('rejects links for groups the creator does not belong to', async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'groups', 'other'), {
        id: 'other',
        name: 'Other',
        ownerUid: outsiderId,
        joinUids: [outsiderId],
      });
    });

    await assertFails(createShareLink(memberFirestore(), 'other-link', {
      groupId: 'other',
    }));
    await assertFails(createShareLink(memberFirestore(), 'missing-link', {
      groupId: 'missing',
    }));
  });

  it('accepts only a short validity period on creation', async () => {
    await assertSucceeds(
      createShareLink(memberFirestore(), 'one-day', {validDays: 1}),
    );
    for (const [index, validDays] of [0, 4, 30, 1.5, '3'].entries()) {
      await assertFails(createShareLink(
        memberFirestore(),
        `days-${index}`,
        {validDays},
      ));
    }
  });

  it('requires server timestamps and the expected fields', async () => {
    const db = memberFirestore();
    const past = new Date('2020-01-01T00:00:00Z');
    for (const key of ['id', 'groupId', 'validDays', 'createdAt',
      'updatedAt']) {
      const data = shareLinkData(`no-${key}`);
      delete data[key];
      await assertFails(setDoc(doc(db, 'shareLinks', `no-${key}`), data));
    }
    await assertFails(
      createShareLink(db, 'old-created', {createdAt: past}),
    );
    await assertFails(
      createShareLink(db, 'old-updated', {updatedAt: past}),
    );
    await assertFails(createShareLink(db, 'extra', {extra: true}));
    await assertFails(createShareLink(db, 'mismatch', {id: 'another'}));
  });

  it('does not allow links to be changed after creation', async () => {
    await seedShareLink();
    const link = doc(memberFirestore(), 'shareLinks', 'invite');

    for (const change of [
      {groupId: 'other'},
      {validDays: 1},
      {createdAt: serverTimestamp()},
      {updatedAt: serverTimestamp()},
      {extra: true},
    ]) {
      await assertFails(updateDoc(link, change));
    }
    await assertFails(createShareLink(memberFirestore(), 'invite'));
  });

  it('allows lookup by ID only', async () => {
    await seedShareLink();
    const anonymous = testEnv.unauthenticatedContext().firestore();

    for (const db of [memberFirestore(), outsiderFirestore()]) {
      await assertFails(getDocs(collection(db, 'shareLinks')));
      await assertFails(getDocs(query(
        collection(db, 'shareLinks'),
        where('groupId', '==', groupId),
      )));
    }
    await assertSucceeds(
      getDoc(doc(outsiderFirestore(), 'shareLinks', 'invite')),
    );
    await assertFails(getDoc(doc(anonymous, 'shareLinks', 'invite')));
  });

  it('allows only group members to delete links', async () => {
    await seedShareLink();

    await assertFails(
      deleteDoc(doc(outsiderFirestore(), 'shareLinks', 'invite')),
    );
    await assertSucceeds(
      deleteDoc(doc(memberFirestore(), 'shareLinks', 'invite')),
    );
  });

  it('allows only group members to upload image files', async () => {
    const imagePath = `group/${groupId}/item/item/image`;
    const memberImage = ref(
      testEnv.authenticatedContext(memberId).storage(),
      imagePath,
    );
    const outsiderImage = ref(
      testEnv.authenticatedContext(outsiderId).storage(),
      imagePath,
    );

    await assertSucceeds(
      uploadString(memberImage, 'image', 'raw', {contentType: 'image/png'}),
    );
    await assertFails(
      uploadString(outsiderImage, 'image', 'raw', {contentType: 'image/png'}),
    );
    await assertFails(
      uploadString(memberImage, 'text', 'raw', {contentType: 'text/plain'}),
    );
  });
});
