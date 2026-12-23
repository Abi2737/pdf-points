/// No-op non-web implementation of the browser modal history bridge.
/// On native Android/iOS, `GoRouterDelegate.popRoute()` handles system back
/// gestures directly on the Navigator stack.
void setWebModalBackHandler(void Function(int token)? handler) {}

int pushWebModalHistory() => 0;

void popWebModalHistory(int token) {}
