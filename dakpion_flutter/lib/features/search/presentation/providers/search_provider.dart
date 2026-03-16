import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/utils/debouncer.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/domain/entities/user.dart';

final searchProvider = StateNotifierProvider<SearchNotifier, SearchState>((ref) {
  return SearchNotifier(ref);
});

class SearchState {
  final List<User> users;
  final bool isLoading;
  final String query;
  final String? error;

  const SearchState({this.users = const [], this.isLoading = false, this.query = '', this.error});

  SearchState copyWith({List<User>? users, bool? isLoading, String? query, String? error}) {
    return SearchState(users: users ?? this.users, isLoading: isLoading ?? this.isLoading, query: query ?? this.query, error: error);
  }
}

class SearchNotifier extends StateNotifier<SearchState> {
  final Ref _ref;
  final _debouncer = Debouncer(delay: const Duration(milliseconds: 400));

  SearchNotifier(this._ref) : super(const SearchState());

  void onQueryChanged(String query) {
    state = state.copyWith(query: query);
    if (query.trim().length < 2) {
      state = state.copyWith(users: [], isLoading: false);
      return;
    }
    state = state.copyWith(isLoading: true);
    _debouncer.run(() => _search(query.trim()));
  }

  Future<void> _search(String query) async {
    try {
      final dio = _ref.read(dioProvider);
      final response = await dio.get(ApiConstants.usersSearch, queryParameters: {'q': query});
      final list = response.data['data'] as List<dynamic>;
      final users = list.map((e) => UserModel.fromJson(e) as User).toList();
      if (mounted) {
        state = state.copyWith(users: users, isLoading: false);
      }
    } on DioException catch (e) {
      if (mounted) {
        state = state.copyWith(isLoading: false, error: mapDioException(e).toString());
      }
    }
  }

  void clear() {
    state = const SearchState();
  }

  @override
  void dispose() {
    _debouncer.cancel();
    super.dispose();
  }
}
