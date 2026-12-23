enum DemoActivity {
  quiz,
  wordClue,
  hotSeat,
  twoTruths,
  storyChain,
  poll;

  int? get correctChoice => switch (this) {
    DemoActivity.quiz => 0,
    DemoActivity.twoTruths => 2,
    _ => null,
  };
}
