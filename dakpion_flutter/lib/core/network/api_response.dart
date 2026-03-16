/// Standard API response wrapper matching the backend format.
class ApiResponse<T> {
  final bool success;
  final T? data;
  final String? message;
  final ApiPagination? pagination;

  const ApiResponse({required this.success, this.data, this.message, this.pagination});

  factory ApiResponse.fromJson(Map<String, dynamic> json, T Function(dynamic)? fromData) {
    return ApiResponse(success: json['success'] ?? false, data: json['data'] != null && fromData != null ? fromData(json['data']) : json['data'], message: json['message'], pagination: json['pagination'] != null ? ApiPagination.fromJson(json['pagination']) : null);
  }
}

class ApiPagination {
  final int page;
  final int limit;
  final int total;
  final int pages;

  const ApiPagination({required this.page, required this.limit, required this.total, required this.pages});

  factory ApiPagination.fromJson(Map<String, dynamic> json) {
    return ApiPagination(page: json['page'] ?? 1, limit: json['limit'] ?? 20, total: json['total'] ?? 0, pages: json['pages'] ?? 1);
  }

  bool get hasMore => page < pages;
}
