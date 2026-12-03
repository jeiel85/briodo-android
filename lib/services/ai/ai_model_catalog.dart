/// 기기에 내려받아 쓰는 언어 모델 목록.
///
/// 모두 LiteRT-LM(.litertlm) 형식이고, 로그인 없이 받을 수 있으며 Apache-2.0 라이선스다.
/// 주소는 Hugging Face 저장소의 특정 커밋에 고정해, 저장소가 바뀌어도 [sha256]으로 검증한 그 파일을 받는다.
class AiModel {
  const AiModel({
    required this.id,
    required this.name,
    required this.fileName,
    required this.url,
    required this.sizeBytes,
    required this.sha256,
    required this.recommendedRamGb,
  });

  /// 설정에 저장하는 식별자.
  final String id;

  /// 화면에 보이는 모델 이름(고유명사라 번역하지 않는다).
  final String name;

  /// 기기에 저장할 파일 이름.
  final String fileName;
  final String url;
  final int sizeBytes;

  /// 내려받은 파일을 검증할 SHA-256(16진 소문자). 직접 입력한 주소는 빈 문자열이라 검증하지 않는다.
  final String sha256;

  /// 무리 없이 돌리는 데 권장하는 기기 램(GB).
  final int recommendedRamGb;

  double get sizeGb => sizeBytes / (1024 * 1024 * 1024);
}

class AiModelCatalog {
  AiModelCatalog._();

  /// 사용자가 주소를 직접 넣는 모델의 식별자.
  static const customId = 'custom';

  static const light = AiModel(
    id: 'qwen3.5-0.8b',
    name: 'Qwen3.5 0.8B',
    fileName: 'Qwen3.5-0.8B_mixed48_h1024.litertlm',
    url:
        'https://huggingface.co/litert-community/Qwen3.5-0.8B/resolve/7c656dc9e84b135df6b702e54fbe14a05c67abb8/Qwen3.5-0.8B_mixed48_h1024.litertlm',
    sizeBytes: 486539264,
    sha256: '61c65dbcaa86461184df1b60a82941c5d3e65fb535411d1b2192ccf222e98b35',
    recommendedRamGb: 6,
  );

  static const accurate = AiModel(
    id: 'qwen2.5-1.5b',
    name: 'Qwen2.5 1.5B Instruct',
    fileName: 'Qwen2.5-1.5B-Instruct_multi-prefill-seq_q8_ekv4096.litertlm',
    url:
        'https://huggingface.co/litert-community/Qwen2.5-1.5B-Instruct/resolve/60257f9f1d00ca1f24cc5ce3b829b4139be1ca2b/Qwen2.5-1.5B-Instruct_multi-prefill-seq_q8_ekv4096.litertlm',
    sizeBytes: 1597922856,
    sha256: 'c4a9b7289365ab80fe599b844b77ad253eb3c53fb0e5d963d699146a6f01255e',
    recommendedRamGb: 8,
  );

  static const all = [light, accurate];
  static const defaultId = 'qwen3.5-0.8b';

  static AiModel? byId(String id) {
    for (final m in all) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// 직접 입력한 주소로 받을 때 쓰는 항목. 주소의 마지막 경로 조각을 파일 이름으로 쓴다.
  static AiModel? custom(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return null;
    if (uri.scheme != 'https' && uri.scheme != 'http') return null;
    var name = uri.pathSegments.isEmpty ? '' : uri.pathSegments.last;
    name = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    if (!name.endsWith('.litertlm')) return null;
    return AiModel(
      id: customId,
      name: name,
      fileName: name,
      url: uri.toString(),
      sizeBytes: 0,
      sha256: '',
      recommendedRamGb: 0,
    );
  }
}
