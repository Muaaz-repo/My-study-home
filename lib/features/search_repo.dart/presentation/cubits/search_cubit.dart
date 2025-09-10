import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_study_home/features/search_repo.dart/domain/search_repo.dart';
import 'package:my_study_home/features/search_repo.dart/presentation/cubits/search_states.dart';

class SearchCubit extends Cubit<SearchState> {
  final SearchRepo searchRepo;

  SearchCubit({required this.searchRepo}) : super(SearchInitial());

  Future<void> searchUsers(String query) async {
    if (query.isEmpty) {
      emit(SearchInitial());
      return;
    }

    try {
      emit(SearchLoading());
      final users = await searchRepo.searchUsers(query);
      emit(SearchLoaded(users));
    } catch (e) {
      emit(SearchError('Failed to search users: $e'));
    }
  }
}
