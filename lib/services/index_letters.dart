/// 목록 옆 색인(ㄱㄴㄷ·A–Z)에 쓰는 첫 글자 계산.
class IndexLetters {
  IndexLetters._();

  /// 한글 첫소리 색인(쌍자음은 예사소리에 묶는다)
  static const hangul = ['ㄱ', 'ㄴ', 'ㄷ', 'ㄹ', 'ㅁ', 'ㅂ', 'ㅅ', 'ㅇ', 'ㅈ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ'];

  static const latin = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M', 'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z'];

  // 첫소리 19개 → 색인 글자(ㄲ→ㄱ, ㄸ→ㄷ, ㅃ→ㅂ, ㅆ→ㅅ, ㅉ→ㅈ)
  static const _choseong = ['ㄱ', 'ㄱ', 'ㄴ', 'ㄷ', 'ㄷ', 'ㄹ', 'ㅁ', 'ㅂ', 'ㅂ', 'ㅅ', 'ㅅ', 'ㅇ', 'ㅈ', 'ㅈ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ'];

  /// [s]의 색인 글자. 한글 음절이면 첫소리, 라틴 글자면 대문자(악센트는 떼어낸다), 그 밖은 '#'.
  static String of(String s) {
    final t = s.trimLeft();
    if (t.isEmpty) return '#';
    final c = t.runes.first;
    if (c >= 0xAC00 && c <= 0xD7A3) return _choseong[(c - 0xAC00) ~/ 588];
    if (c >= 0x3131 && c <= 0x314E) {
      final j = String.fromCharCode(c);
      const doubles = {'ㄲ': 'ㄱ', 'ㄸ': 'ㄷ', 'ㅃ': 'ㅂ', 'ㅆ': 'ㅅ', 'ㅉ': 'ㅈ'};
      return doubles[j] ?? (hangul.contains(j) ? j : '#');
    }
    final up = _stripAccent(String.fromCharCode(c)).toUpperCase();
    return latin.contains(up) ? up : '#';
  }

  static String _stripAccent(String ch) {
    const from = 'ÀÁÂÃÄÅàáâãäåÇçÈÉÊËèéêëÌÍÎÏìíîïÑñÒÓÔÕÖØòóôõöøÙÚÛÜùúûüÝýÿ';
    const to = 'AAAAAAaaaaaaCcEEEEeeeeIIIIiiiiNnOOOOOOooooooUUUUuuuuYyy';
    final i = from.indexOf(ch);
    return i < 0 ? ch : to[i];
  }

  /// 정렬된 [labels]에서 색인 글자마다 처음 나오는 자리. 해당 글자가 없으면 다음 글자의 자리로 간다.
  static Map<String, int> firstIndex(List<String> labels, List<String> letters) {
    final first = <String, int>{};
    for (var i = 0; i < labels.length; i++) {
      first.putIfAbsent(of(labels[i]), () => i);
    }
    final out = <String, int>{};
    var next = labels.length;
    for (final l in letters.reversed) {
      next = first[l] ?? next;
      out[l] = next;
    }
    return out;
  }
}
