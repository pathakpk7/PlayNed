import 'dart:js_interop';

@JS('eval')
external JSAny? _jsEval(JSString code);

bool isStandaloneAppImpl() {
  if (Uri.base.queryParameters['mode'] == 'app') {
    return true;
  }
  try {
    final res = _jsEval(
      '(()=>{return Boolean((window.matchMedia&&window.matchMedia("(display-mode: standalone)").matches)||window.navigator.standalone===true);})()'
          .toJS,
    );
    if (res is JSBoolean) {
      return res.toDart;
    }
  } catch (_) {}
  return false;
}
