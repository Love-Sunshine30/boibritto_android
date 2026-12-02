/// Single source of truth for selectable genres — used by the Feed's
/// filter chips and BookFormScreen's genre picker, so the two lists can't
/// drift apart. Free text until the backend defines a real enum (today's
/// contract treats `genre` as a plain string).
const kBookGenres = ['Fiction', 'Non-fiction', 'Textbook', 'Sci-fi', 'Other'];