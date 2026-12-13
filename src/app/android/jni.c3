// Minimal JNI access through the JNINativeInterface function table. Slot numbers are the
// positions in `struct JNINativeInterface` of the NDK's jni.h.
module tuner::app::android @feat(ANDROID);

union JValue
{
	CInt i;
	long j;
	void* l;
}

const int JNI_FIND_CLASS           = 6;
const int JNI_EXCEPTION_CLEAR      = 17;
const int JNI_DELETE_LOCAL_REF     = 23;
const int JNI_GET_OBJECT_CLASS     = 31;
const int JNI_GET_METHOD_ID        = 33;
const int JNI_CALL_OBJECT_METHOD_A = 36;
const int JNI_CALL_INT_METHOD_A    = 51;
const int JNI_CALL_VOID_METHOD_A   = 63;
const int JNI_NEW_STRING_UTF       = 167;
const int JNI_NEW_OBJECT_ARRAY     = 172;
const int JNI_EXCEPTION_CHECK      = 228;

alias FindClassFn = fn void* (void* env, ZString name);
alias ExceptionClearFn = fn void(void* env);
alias DeleteLocalRefFn = fn void(void* env, void* obj);
alias GetObjectClassFn = fn void* (void* env, void* obj);
alias GetMethodIdFn = fn void* (void* env, void* cls, ZString name, ZString signature);
alias CallObjectMethodAFn = fn void* (void* env, void* obj, void* method, JValue* args);
alias CallIntMethodAFn = fn CInt(void* env, void* obj, void* method, JValue* args);
alias CallVoidMethodAFn = fn void(void* env, void* obj, void* method, JValue* args);
alias NewStringUtfFn = fn void* (void* env, ZString text);
alias NewObjectArrayFn = fn void* (void* env, CInt len, void* cls, void* initial);
alias ExceptionCheckFn = fn char(void* env);

<* A JNIEnv of the calling thread. *>
struct Jni
{
	void* env;
}

macro Jni.@slot(&self, $Fn, int slot) => ($Fn)(*(void***)self.env)[slot];

fn void Jni.delete_local(&self, void* obj)
{
	if (obj) self.@slot(DeleteLocalRefFn, JNI_DELETE_LOCAL_REF)(self.env, obj);
}

<* Clears a pending Java exception; returns whether there was one. *>
fn bool Jni.failed(&self)
{
	if (!self.@slot(ExceptionCheckFn, JNI_EXCEPTION_CHECK)(self.env)) return false;
	self.@slot(ExceptionClearFn, JNI_EXCEPTION_CLEAR)(self.env);
	return true;
}

<* Null if the method does not exist. *>
fn void* Jni.method(&self, void* obj, ZString name, ZString signature)
{
	void* cls = self.@slot(GetObjectClassFn, JNI_GET_OBJECT_CLASS)(self.env, obj);
	defer self.delete_local(cls);
	void* method = self.@slot(GetMethodIdFn, JNI_GET_METHOD_ID)(self.env, cls, name, signature);
	return self.failed() ? null : method;
}

<* A local reference, or null on failure. *>
fn void* Jni.call_object(&self, void* obj, ZString name, ZString signature, JValue* args = null)
{
	if (!obj) return null;
	void* method = self.method(obj, name, signature);
	if (!method) return null;
	void* result = self.@slot(CallObjectMethodAFn, JNI_CALL_OBJECT_METHOD_A)(self.env, obj, method, args);
	return self.failed() ? null : result;
}

fn CInt? Jni.call_int(&self, void* obj, ZString name, ZString signature, JValue* args = null)
{
	void* method = self.method(obj, name, signature);
	if (!method) return NOT_FOUND~;
	CInt result = self.@slot(CallIntMethodAFn, JNI_CALL_INT_METHOD_A)(self.env, obj, method, args);
	if (self.failed()) return NOT_FOUND~;
	return result;
}

fn void Jni.call_void(&self, void* obj, ZString name, ZString signature, JValue* args = null)
{
	void* method = self.method(obj, name, signature);
	if (!method) return;
	self.@slot(CallVoidMethodAFn, JNI_CALL_VOID_METHOD_A)(self.env, obj, method, args);
	self.failed();
}

fn void* Jni.new_string(&self, ZString text) => self.@slot(NewStringUtfFn, JNI_NEW_STRING_UTF)(self.env, text);

/* Activity calls; UI thread only, where ANativeActivity.env is valid. */

const ZString RECORD_AUDIO = "android.permission.RECORD_AUDIO";

fn bool has_mic_permission(ANativeActivity* activity)
{
	Jni jni          = { activity.env };
	void* permission = jni.new_string(RECORD_AUDIO);
	defer jni.delete_local(permission);
	JValue[1] args = { { .l = permission } };
	CInt? granted  = jni.call_int(activity.clazz, "checkSelfPermission", "(Ljava/lang/String;)I", &args);
	return (granted ?? -1) == 0;
}

fn void request_mic_permission(ANativeActivity* activity)
{
	Jni jni          = { activity.env };
	void* permission = jni.new_string(RECORD_AUDIO);
	defer jni.delete_local(permission);
	void* string_class = jni.@slot(FindClassFn, JNI_FIND_CLASS)(jni.env, "java/lang/String");
	defer jni.delete_local(string_class);
	if (jni.failed()) return;
	void* permissions = jni.@slot(NewObjectArrayFn, JNI_NEW_OBJECT_ARRAY)(jni.env, 1, string_class, permission);
	defer jni.delete_local(permissions);
	if (jni.failed()) return;
	JValue[2] args = { { .l = permissions }, { .i = 0 } };
	jni.call_void(activity.clazz, "requestPermissions", "([Ljava/lang/String;I)V", &args);
}

<* System bar insets in pixels: left, top, right, bottom. Zero before the window has insets. *>
fn float[4] system_bar_insets(ANativeActivity* activity)
{
	Jni jni      = { activity.env };
	void* window = jni.call_object(activity.clazz, "getWindow", "()Landroid/view/Window;");
	defer jni.delete_local(window);
	void* decor = jni.call_object(window, "getDecorView", "()Landroid/view/View;");
	defer jni.delete_local(decor);
	void* insets = jni.call_object(decor, "getRootWindowInsets", "()Landroid/view/WindowInsets;");
	defer jni.delete_local(insets);
	if (!insets) return {};
	return {
		(float)(jni.call_int(insets, "getSystemWindowInsetLeft", "()I") ?? 0),
		(float)(jni.call_int(insets, "getSystemWindowInsetTop", "()I") ?? 0),
		(float)(jni.call_int(insets, "getSystemWindowInsetRight", "()I") ?? 0),
		(float)(jni.call_int(insets, "getSystemWindowInsetBottom", "()I") ?? 0),
	};
}