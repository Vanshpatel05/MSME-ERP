import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../models/branch_model.dart';

class BranchRepository {
  final ApiClient _apiClient;

  BranchRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  Future<List<BranchModel>> getBranches() async {
    final response = await _apiClient.get(ApiEndpoints.branches);

    List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map && response['data'] is List) {
      list = response['data'] as List;
    } else {
      list = [];
    }

    return list
        .map((e) => BranchModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
