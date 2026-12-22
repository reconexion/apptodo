/// Lugares por los que viaja el gato, en orden. Cambia al completar una
/// mision.
enum CatPlace {
  field,
  space,
  desert,
  water,
  antarctic,
  forest,
  city;

  CatPlace get next => values[(index + 1) % values.length];
}
