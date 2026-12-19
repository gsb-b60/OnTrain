import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/data/object/pt_filter.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:ontrain/repo/favoriteRepository.dart';
import 'package:ontrain/repo/ptRepository.dart';

class PTController extends ChangeNotifier {
  final Ptrepository repo;
  final FavoriteRepository favoriteRepository;
  final AuthController authController;
  final Bookingcontroller bookingController;

  PTController({
    required this.repo,
    required this.favoriteRepository,
    required this.authController,
    required this.bookingController,
  }) {
    authController.addListener(_handleAuthChanged);
  }

  static const int pageSize = 10;

  List<PT> _allPts = [];
  List<PT> _pts = [];
  int _currentPage = 0;
  bool _isLoadingMore = false;
  bool _hasMore = true;

  List<PT> get pts => _pts;
  int get currentPage => _currentPage;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  bool get hasPreviousPage => _currentPage > 0;

  ViewState _state = ViewState.idle;
  ViewState get state => _state;

  String? _error;
  String? get error => _error;

  bool get isLoading => _state == ViewState.loading;

  String _currentQuery = "";
  String? _currentSpecialty;
  String? get currentSpecialty => _currentSpecialty;

  PTFilter _filter = const PTFilter();
  PTFilter get filter => _filter;

  Set<String> _favoritePtIds = <String>{};

  /// Ids of the trainers the signed-in user has favourited.
  Set<String> get favoritePtIds => Set.unmodifiable(_favoritePtIds);

  String? _favoriteUserId;
  String? _favoriteError;

  /// The last favourite read/write failure, if any. Cleared on the next
  /// attempt so the UI can show it once.
  String? get favoriteError => _favoriteError;

  List<PT> _favoritePTs = [];

  /// Full trainer profiles for the signed-in user's favourites, newest first.
  /// Populated by [loadFavoritePTs] so favorites outside the loaded PT-list
  /// page are still available to the favourites screen.
  List<PT> get favoritePTs => List.unmodifiable(_favoritePTs);

  ViewState _favoritesState = ViewState.idle;
  ViewState get favoritesState => _favoritesState;

  String? _favoritesError;

  /// The last failure from [loadFavoritePTs], shown by the favourites screen.
  String? get favoritesError => _favoritesError;

  bool get isLoadingFavorites => _favoritesState == ViewState.loading;

  bool isFavorite(String ptId) => _favoritePtIds.contains(ptId);

  /// True when anything is narrowing the list: search, specialty or filters.
  bool get hasActiveFilters =>
      _currentQuery.isNotEmpty || _currentSpecialty != null || _filter.isActive;

  PT? _selectedPT;
  PT? get selectedPT => _selectedPT;

  void selectPT(PT pt) {
    _selectedPT = pt;
  }

  Future<void> getPTs() => _loadPTs();

  /// Reloads from the repository even when trainers are already cached.
  /// Used by the error screen's retry action.
  Future<void> refreshPTs() => _loadPTs(force: true);

  Future<void> _loadPTs({bool force = false}) async {
    if (!force && _allPts.isNotEmpty) return;

    _state = ViewState.loading;
    _error = null;
    _isLoadingMore = false;
    notifyListeners();

    _currentPage = 0;
    _hasMore = true;

    final result = await repo.getPTsPage(offset: 0, limit: pageSize);
    if (result.isError) {
      _allPts = [];
      _pts = [];
      _error = result.error?.message ?? 'Could not load trainers';
      _state = ViewState.error;
    } else {
      final trainers = result.data ?? <PT>[];
      _allPts = trainers;
      _hasMore = trainers.length == pageSize;
      _applyFilter();
      _syncFavoriteFlags();
      _state = ViewState.success;
    }
    notifyListeners();
  }

  Future<void> loadNextPage() async {
    if (_isLoadingMore || !_hasMore || _state == ViewState.error) return;

    await _loadPage(_currentPage + 1);
  }

  Future<void> loadPreviousPage() async {
    if (_isLoadingMore || !hasPreviousPage || _state == ViewState.error) {
      return;
    }

    await _loadPage(_currentPage - 1);
  }

  Future<void> _loadPage(int page) async {
    _isLoadingMore = true;
    notifyListeners();

    final result = await repo.getPTsPage(
      offset: page * pageSize,
      limit: pageSize,
    );
    if (result.isError) {
      _isLoadingMore = false;
      _error = result.error?.message ?? 'Could not load trainers';
      notifyListeners();
      return;
    }

    final trainers = result.data ?? <PT>[];
    _currentPage = page;
    _allPts = trainers;
    _hasMore = trainers.length == pageSize;
    _applyFilter();
    _syncFavoriteFlags();
    _isLoadingMore = false;
    notifyListeners();
  }

  Future<void> initController() async {
    await getPTs();
  }

  void filterByName(String query) {
    _currentQuery = query.trim().toLowerCase();
    _applyFilter();
    notifyListeners();
  }

  void filterBySpecialty(String? specialty) {
    _currentSpecialty = specialty;
    _applyFilter();
    notifyListeners();
  }

  /// Applies the gender / experience / age / rating filters from the filter
  /// page. The list is filtered in memory because `getPTsWithLimit` already
  /// loads the active trainers for discovery.
  void applyFilter(PTFilter filter) {
    _filter = filter;
    _applyFilter();
    notifyListeners();
  }

  /// Clears only the advanced filters, keeping search and specialty intact.
  void clearAdvancedFilter() {
    if (!_filter.isActive) return;
    _filter = const PTFilter();
    _applyFilter();
    notifyListeners();
  }

  void _applyFilter() {
    Iterable<PT> result = _allPts;
    if (_currentQuery.isNotEmpty) {
      result = result.where(
        (pt) =>
            pt.fullName.toLowerCase().contains(_currentQuery) ||
            pt.headline.toLowerCase().contains(_currentQuery),
      );
    }
    if (_currentSpecialty != null) {
      final keyword = _currentSpecialty!.toLowerCase();
      result = result.where(
        (pt) =>
            pt.bio.toLowerCase().contains(keyword) ||
            pt.headline.toLowerCase().contains(keyword),
      );
    }
    if (_filter.isActive) {
      result = result.where(_filter.matches);
    }
    _pts = result.toList();
  }

  void clearFilter() {
    _currentQuery = "";
    _currentSpecialty = null;
    _filter = const PTFilter();
    _pts = List.from(_allPts);
    notifyListeners();
  }

  /// Toggles a favourite optimistically and rolls the heart back if the
  /// write fails, so the UI never claims a favourite was saved when it wasn't.
  Future<void> toggleFavorite(String ptId) async {
    final userId = authController.user?.id;
    if (userId == null) {
      _favoriteError = 'Sign in to save favorite trainers';
      notifyListeners();
      return;
    }

    final wasFavorite = _favoritePtIds.contains(ptId);
    _favoriteError = null;
    if (wasFavorite) {
      _favoritePtIds.remove(ptId);
    } else {
      _favoritePtIds.add(ptId);
    }
    _syncFavoriteFlags();
    notifyListeners();

    final result = wasFavorite
        ? await favoriteRepository.removeFavorite(clientId: userId, ptId: ptId)
        : await favoriteRepository.addFavorite(clientId: userId, ptId: ptId);

    if (result.isError) {
      if (wasFavorite) {
        _favoritePtIds.add(ptId);
      } else {
        _favoritePtIds.remove(ptId);
      }
      _favoriteError = result.error?.message ?? 'Could not update favorite';
      _syncFavoriteFlags();
      notifyListeners();
    }
  }

  /// Loads the signed-in user's favourites, e.g. after a restart. Unlike the
  /// in-memory toggle this survives app restarts and list reloads.
  Future<void> loadFavorites() async {
    final userId = authController.user?.id;
    _favoriteUserId = userId;
    if (userId == null) {
      _favoritePtIds.clear();
      _favoritePTs = [];
      _favoriteError = null;
      _syncFavoriteFlags();
      notifyListeners();
      return;
    }

    final result = await favoriteRepository.fetchFavoritePtIds(userId);
    // A sign-out or account switch may land while the request is in flight.
    if (_favoriteUserId != userId) return;

    if (result.isError) {
      _favoriteError = result.error?.message ?? 'Could not load favorites';
    } else {
      _favoritePtIds = result.data ?? <String>{};
      _favoritePTs = _favoritePTs
          .where((pt) => _favoritePtIds.contains(pt.id))
          .toList();
      _favoriteError = null;
      _syncFavoriteFlags();
    }
    notifyListeners();
  }

  /// Loads the signed-in user's favourited trainers with their profiles for
  /// the favourites screen. Also syncs [favoritePtIds] so every heart matches
  /// what the server returned.
  Future<void> loadFavoritePTs() async {
    final userId = authController.user?.id;
    _favoriteUserId = userId;
    if (userId == null) {
      _favoritePTs = [];
      _favoritePtIds.clear();
      _favoritesState = ViewState.success;
      _favoritesError = null;
      _syncFavoriteFlags();
      notifyListeners();
      return;
    }

    _favoritesState = ViewState.loading;
    _favoritesError = null;
    notifyListeners();

    final result = await favoriteRepository.fetchFavoritePTs(userId);
    // A sign-out or account switch may land while the request is in flight.
    if (_favoriteUserId != userId) return;

    if (result.isError) {
      _favoritesError = result.error?.message ?? 'Could not load favorites';
      _favoritesState = ViewState.error;
      notifyListeners();
      return;
    }

    _favoritePTs = List.of(result.data ?? <PT>[]);
    _favoritePtIds = {for (final pt in _favoritePTs) pt.id};
    _syncFavoriteFlags();
    _favoritesState = ViewState.success;
    notifyListeners();
  }

  void _handleAuthChanged() {
    final userId = authController.user?.id;
    if (userId == _favoriteUserId) return;
    _favoriteUserId = userId;
    _favoritePTs = [];
    _favoritesState = ViewState.idle;
    _favoritesError = null;
    unawaited(loadFavorites());
  }

  /// Keeps the legacy [PT.isFavorite] flag in sync for widgets that still read
  /// it directly.
  void _syncFavoriteFlags() {
    for (final pt in _allPts) {
      pt.isFavorite = _favoritePtIds.contains(pt.id);
    }
    for (final pt in _pts) {
      pt.isFavorite = _favoritePtIds.contains(pt.id);
    }
    for (final pt in _favoritePTs) {
      pt.isFavorite = _favoritePtIds.contains(pt.id);
    }
    final selected = _selectedPT;
    if (selected != null) {
      selected.isFavorite = _favoritePtIds.contains(selected.id);
    }
  }

  @override
  void dispose() {
    authController.removeListener(_handleAuthChanged);
    super.dispose();
  }

  Future<PT?> searchPTByName(String query) async {
    _state = ViewState.loading;
    _error = null;
    notifyListeners();

    final result = await repo.searchPTsByName(query);
    if (result.isError) {
      _pts = [];
      _error = result.error?.message ?? 'Could not search trainers';
      _state = ViewState.error;
      notifyListeners();
      return null;
    }

    final data = result.data ?? [];
    _pts = data;
    _syncFavoriteFlags();
    _state = ViewState.success;
    notifyListeners();
    return data.isNotEmpty ? data.first : null;
  }
}
