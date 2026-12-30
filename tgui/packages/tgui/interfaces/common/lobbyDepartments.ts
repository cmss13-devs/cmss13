// Moved this out of LateJoin.tsx so readied up roles can follow the crew manifest order too
export const lobbyDepartments = [
  ['command', 'Command'],
  ['auxiliary', 'Auxiliary Combat Support'],
  ['marines', 'Marines'],
  ['security', 'Military Police'],
  ['engineering', 'Engineering'],
  ['requisitions', 'Requisitions'],
  ['medical', 'Medbay'],
  ['miscellaneous', 'Miscellaneous'],
  ['other', 'Other'],
] as const;
