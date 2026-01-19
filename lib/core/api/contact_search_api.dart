import '../utils/logger.dart';
import 'api_core.dart';
import 'models/profile_models.dart';

/// API для поиска контактов
class ContactSearchApi {
  static const String _tag = 'ContactSearchApi';
  
  final ApiCore _apiCore;

  ContactSearchApi({required ApiCore apiCore}) : _apiCore = apiCore;

  /// Поиск контактов по запросу
  Future<List<Contact>> searchContacts(String query) async {
    try {
      AppLogger.d('🔍 Searching contacts: "$query"', _tag);
      
      final response = await _apiCore.get(
        path: '/contacts/search',
        queryParameters: {'q': query},
      );

      List<Contact> contacts = [];
      
      if (response is List) {
        contacts = (response)
            .map((e) => Contact.fromJson(e as Map<String, dynamic>))
            .toList();
      } else if (response is Map) {
        final data = response as Map<String, dynamic>;
        if (data.containsKey('contacts')) {
          contacts = (data['contacts'] as List)
              .map((e) => Contact.fromJson(e as Map<String, dynamic>))
              .toList();
        } else if (data.containsKey('data')) {
          contacts = (data['data'] as List)
              .map((e) => Contact.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      }

      AppLogger.i('✅ Found ${contacts.length} contacts for query: "$query"', _tag);
      return contacts;
    } catch (e) {
      AppLogger.e('Error searching contacts: $e', _tag);
      rethrow;
    }
  }

  /// Получить контакт по ID
  Future<Contact> getContact(String userId) async {
    try {
      AppLogger.d('👤 Fetching contact: $userId', _tag);
      
      final response = await _apiCore.get(
        path: '/contacts/$userId',
      );

      final contact = Contact.fromJson(response as Map<String, dynamic>);
      AppLogger.i('✅ Contact fetched: $userId', _tag);
      return contact;
    } catch (e) {
      AppLogger.e('Error fetching contact: $e', _tag);
      rethrow;
    }
  }

  /// Получить список контактов с пагинацией
  Future<ContactsResponse> getContacts({
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      AppLogger.d('👥 Fetching contacts (page=$page, size=$pageSize)', _tag);
      
      final response = await _apiCore.get(
        path: '/contacts',
        queryParameters: {
          'page': page,
          'page_size': pageSize,
        },
      );

      final contactsResponse = ContactsResponse.fromJson(response as Map<String, dynamic>);
      AppLogger.i('✅ Fetched ${contactsResponse.contacts.length} contacts', _tag);
      return contactsResponse;
    } catch (e) {
      AppLogger.e('Error fetching contacts: $e', _tag);
      rethrow;
    }
  }
}
