Map<String, dynamic> taskRow(int n, String status, {String channel = 'c1'}) => {
  'id': 't$n',
  'taskNumber': n,
  'title': 'Task $n',
  'channelId': channel,
  'channelName': channel == 'c1' ? 'General' : 'Secret',
  'channelType': 'channel',
  'status': status,
  'createdByType': 'user',
  'createdById': 'alice',
  'createdByName': 'Alice',
};
