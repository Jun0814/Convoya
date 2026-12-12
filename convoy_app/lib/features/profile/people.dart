import 'package:convoy_app/core/api/api.dart';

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

final List<Person> dataPeople = [];
final List<String> dataFriendIds = [];
final List<String> dataRequestedIds = [];

Person personFrom(Map<String, dynamic> json) {
  return Person(
    id: json['id'] as String,
    name: json['name'] as String,
    username: json['username'] as String,
    email: json['email'] as String,
  );
}

Future<void> reloadFriends() async {
  final data = await Api.get('/api/friends');
  final friends = (data['friends'] as List)
      .map((item) => personFrom(item as Map<String, dynamic>))
      .toList();
  dataFriendIds
    ..clear()
    ..addAll(friends.map((person) => person.id));
  dataPeople
    ..clear()
    ..addAll(friends);
}

Future<void> lookupPeople(String query) async {
  final text = query.trim();
  if (text.isEmpty) {
    await reloadFriends();
    return;
  }
  final data = await Api.get('/api/people?q=${Uri.encodeQueryComponent(text)}');
  final found = (data['people'] as List).cast<Map<String, dynamic>>();
  dataPeople.removeWhere((person) => !dataFriendIds.contains(person.id));
  for (final json in found) {
    final person = personFrom(json);
    dataPeople.removeWhere((item) => item.id == person.id);
    dataPeople.add(person);
    if (json['request'] == 'sent') {
      if (!dataRequestedIds.contains(person.id)) {
        dataRequestedIds.add(person.id);
      }
    } else {
      dataRequestedIds.remove(person.id);
    }
  }
}

List<Person> get dataFriends {
  final friends = <Person>[];
  for (final person in dataPeople) {
    if (dataFriendIds.contains(person.id)) {
      friends.add(person);
    }
  }
  return friends;
}

bool isFriend(String id) {
  return dataFriendIds.contains(id);
}

bool isRequested(String id) {
  return dataRequestedIds.contains(id);
}

Future<String?> addFriend(String username) async {
  try {
    await Api.post('/api/friends', {'username': username});
    await reloadFriends();
    return null;
  } on ApiException catch (error) {
    return error.message;
  }
}

Future<String?> removeFriend(String id) async {
  try {
    await Api.delete('/api/friends/$id');
    await reloadFriends();
    return null;
  } on ApiException catch (error) {
    return error.message;
  }
}

Person? findPersonByUsername(String username) {
  final key = username.trim().toLowerCase().replaceAll('@', '');
  for (final person in dataPeople) {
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
  for (final person in dataPeople) {
    if (person.name.toLowerCase().contains(text) ||
        person.email.toLowerCase().contains(text) ||
        person.username.contains(text)) {
      matches.add(person);
    }
  }
  return matches;
}
