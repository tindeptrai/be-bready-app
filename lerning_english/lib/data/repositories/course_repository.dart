import '../models/course.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';

class CourseRepository {
  final _dio = ApiClient().dio;

  Future<List<Course>> getAll() async {
    final resp = await _dio.get(ApiEndpoints.courses);
    return (resp.data as List).map((j) => Course.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<Course> createViaApi(Course course) async {
    final resp = await _dio.post(ApiEndpoints.courses, data: {
      'id': course.id != 'tmp' ? course.id : null,
      'name': course.name,
      'description': course.description,
    });
    return Course.fromJson(resp.data as Map<String, dynamic>);
  }

  Future<void> updateViaApi(Course course) async {
    await _dio.put('${ApiEndpoints.courses}/${course.id}', data: {
      'name': course.name,
      'description': course.description,
    });
  }

  Future<void> deleteViaApi(String id) async {
    await _dio.delete('${ApiEndpoints.courses}/$id');
  }
}
