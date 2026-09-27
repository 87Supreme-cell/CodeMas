/// The app's colour themes, in the order the picker shows them.
///
/// Saved by [name], so renaming a value sends learners who picked it back
/// to [fallback].
enum ThemeChoice {
  classroom('Classroom'),
  cyberpunk('Cyberpunk'),
  deepFocus('Deep Focus'),
  sageStudio('Sage Studio');

  const ThemeChoice(this.label);

  final String label;

  static const ThemeChoice fallback = ThemeChoice.classroom;
}
