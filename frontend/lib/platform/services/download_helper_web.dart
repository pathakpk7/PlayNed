import 'dart:convert';
import 'dart:js_interop';

@JS('triggerPlayNedInstall')
external JSPromise<JSBoolean>? _jsTriggerInstall();

@JS('eval')
external JSAny? _jsEval(JSString code);

Future<bool> triggerWebPwaInstallImpl() async {
  try {
    final promise = _jsTriggerInstall();
    if (promise == null) return false;
    final res = await promise.toDart;
    return res.toDart;
  } catch (_) {
    return false;
  }
}

void downloadTextAssetImpl(String filename, String contents) {
  try {
    final bytes = utf8.encode(contents);
    final base64Data = base64Encode(bytes);
    final safeName = jsonEncode(filename);
    final dataUri = jsonEncode('data:application/json;charset=utf-8;base64,$base64Data');
    _jsEval(
      '(()=>{var a=document.createElement("a");a.href=$dataUri;a.download=$safeName;document.body.appendChild(a);a.click();a.remove();})()'
          .toJS,
    );
  } catch (_) {}
}

bool get isWebPlatformImpl => true;
