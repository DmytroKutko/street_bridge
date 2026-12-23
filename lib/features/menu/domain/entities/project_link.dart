/// Public project pages linked from the Web Main Menu footer.
///
/// This is the only place that holds their URLs.
enum ProjectLink {
  github('https://github.com/DmytroKutko/street_bridge'),

  // TODO(DmytroKutko): replace with the channel URL once it is ready.
  youtube('https://www.youtube.com');

  ProjectLink(this._url);

  final String _url;

  Uri get uri => Uri.parse(_url);
}
