// ignore_for_file: constant_identifier_names

const kUSER_INFO = 'bitplus_current_user';
const kUSER_TOKEN = 'bitplus_user_token';
const kAppInfo = 'BitBlus App';

/// Address of the BitPlus Go server. Choose it when building:
/// `flutter build apk --dart-define=API_URL=https://your-server`
const kEND_POINT_URL =
    String.fromEnvironment('API_URL', defaultValue: 'https://bitplus.so');
