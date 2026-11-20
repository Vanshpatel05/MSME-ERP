import 'package:flutter/foundation.dart';
import '../core/storage/local_storage.dart';
import '../models/branch_model.dart';
import '../repositories/branch_repository.dart';

class BranchProvider extends ChangeNotifier {
  final BranchRepository _branchRepository;
  final LocalStorage _storage;

  List<BranchModel> _branches = [];
  String? _selectedBranchId; // null or 'all' means all branches
  bool _isLoading = false;
  String? _errorMessage;

  BranchProvider({
    required BranchRepository branchRepository,
    required LocalStorage storage,
  })  : _branchRepository = branchRepository,
        _storage = storage {
    _selectedBranchId = _storage.getSelectedBranchId();
  }

  List<BranchModel> get branches => _branches;
  String? get selectedBranchId => _selectedBranchId;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool get isAllBranches =>
      _selectedBranchId == null || _selectedBranchId == 'all' || _selectedBranchId!.isEmpty;

  BranchModel? get selectedBranch {
    if (isAllBranches) return null;
    try {
      return _branches.firstWhere((b) => b.id == _selectedBranchId);
    } catch (_) {
      return null;
    }
  }

  String get selectedBranchName {
    if (isAllBranches) return 'All Branches';
    return selectedBranch?.code ?? 'Branch';
  }

  BranchModel? get dcd01 {
    try {
      return _branches.firstWhere((b) => b.code == 'DCD-01');
    } catch (_) {
      return null;
    }
  }

  BranchModel? get dcd02 {
    try {
      return _branches.firstWhere((b) => b.code == 'DCD-02');
    } catch (_) {
      return null;
    }
  }

  Future<void> loadBranches() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _branches = await _branchRepository.getBranches();
      // If selected branch is not in list (or no branch selected), default to first branch or keep all
      if (_selectedBranchId != null &&
          _selectedBranchId != 'all' &&
          !_branches.any((b) => b.id == _selectedBranchId)) {
        _selectedBranchId = _branches.isNotEmpty ? _branches.first.id : null;
        await _storage.setSelectedBranchId(_selectedBranchId);
      }
      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<void> selectBranch(String? branchId) async {
    _selectedBranchId = branchId;
    await _storage.setSelectedBranchId(branchId);
    notifyListeners();
  }

  String getBranchName(String? branchId) {
    if (branchId == null || branchId.isEmpty) return 'Branch';
    try {
      final b = _branches.firstWhere((element) => element.id == branchId);
      return '${b.code} • ${b.address ?? b.name}';
    } catch (_) {
      return 'Branch';
    }
  }
}
