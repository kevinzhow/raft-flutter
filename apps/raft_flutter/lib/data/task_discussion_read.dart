final _taskDiscussions = Expando<bool>();

bool isTaskDiscussion(Object controller) =>
    _taskDiscussions[controller] == true;

void admitTaskDiscussion(Object controller) {
  _taskDiscussions[controller] = true;
}
