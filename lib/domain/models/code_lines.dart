/// The lines of [source] as the lesson's code card shows them, with trailing
/// blank lines dropped, so line numbers in teacher notes and find-the-mistake
/// rounds match the card.
List<String> codeLines(String source) =>
    List.unmodifiable(source.trimRight().split('\n'));
