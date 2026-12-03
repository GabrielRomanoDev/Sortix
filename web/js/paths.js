// Firestore paths, built only here (section 13.5).
export const paths = Object.freeze({
  token: (token) => `tokens/${token}`,
  assignment: (token) => `assignments/${token}`,
  participant: (groupId, participantId) => `groups/${groupId}/participants/${participantId}`,
  wishList: (groupId, participantId) => `groups/${groupId}/wishLists/${participantId}`,
});
