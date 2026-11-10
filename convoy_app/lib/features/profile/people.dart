class Person {
  const Person({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
  });

  final String id;
  final String name;
  final String username;
  final String email;
}

// MOCK DATA ONLY — Replace with backend integration in a later phase.
const List<Person> mockPeople = [
  Person(
    id: 'p-aina',
    name: 'Aina Rahman',
    username: 'aina',
    email: 'aina@example.com',
  ),
  Person(
    id: 'p-daniel',
    name: 'Daniel Tan',
    username: 'daniel',
    email: 'daniel@example.com',
  ),
  Person(
    id: 'p-mei',
    name: 'Mei Ling',
    username: 'mei',
    email: 'mei@example.com',
  ),
  Person(
    id: 'p-hafiz',
    name: 'Hafiz',
    username: 'hafiz',
    email: 'hafiz@example.com',
  ),
  Person(
    id: 'p-sarah',
    name: 'Sarah Ong',
    username: 'sarah',
    email: 'sarah@example.com',
  ),
  Person(
    id: 'p-priya',
    name: 'Priya Nair',
    username: 'priya',
    email: 'priya@example.com',
  ),
];

// People the signed-in user has already added.
final List<String> mockFriendIds = ['p-aina', 'p-daniel'];

List<Person> get mockFriends {
  final friends = <Person>[];
  for (final person in mockPeople) {
    if (mockFriendIds.contains(person.id)) {
      friends.add(person);
    }
  }
  return friends;
}

bool isFriend(String id) {
  return mockFriendIds.contains(id);
}

void addFriend(String id) {
  if (!mockFriendIds.contains(id)) {
    mockFriendIds.add(id);
  }
}

void removeFriend(String id) {
  mockFriendIds.remove(id);
}

Person? findPersonByUsername(String username) {
  final key = username.trim().toLowerCase().replaceAll('@', '');
  for (final person in mockPeople) {
    if (person.username == key) {
      return person;
    }
  }
  return null;
}

// Matches a name, an email, or a username. An empty query returns nothing.
List<Person> searchPeople(String query) {
  final text = query.trim().toLowerCase().replaceAll('@', '');
  if (text.isEmpty) {
    return const [];
  }
  final matches = <Person>[];
  for (final person in mockPeople) {
    if (person.name.toLowerCase().contains(text) ||
        person.email.toLowerCase().contains(text) ||
        person.username.contains(text)) {
      matches.add(person);
    }
  }
  return matches;
}
