bool isSupportedServiceOrigin(
  Uri origin, {
  bool allowLocalDevelopmentHttp = false,
}) {
  if (origin.host.isEmpty ||
      origin.userInfo.isNotEmpty ||
      origin.hasQuery ||
      origin.hasFragment ||
      (origin.path.isNotEmpty && origin.path != '/')) {
    return false;
  }

  if (origin.scheme == 'https') return true;

  return allowLocalDevelopmentHttp &&
      origin.scheme == 'http' &&
      origin.port == 4200 &&
      {'localhost', '127.0.0.1'}.contains(origin.host.toLowerCase());
}
