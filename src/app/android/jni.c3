module tuner::app::android::jni @feat(ANDROID);

<* A JNIEnv of the calling thread. *>
struct Jni
{
	JniEnv* env;
}

macro JniNativeInterface* Jni.fns(&self) => *self.env;

fn void Jni.delete_local(&self, JObject* obj)
{
	if (obj) self.fns().delete_local_ref(self.env, obj);
}

<* Clears a pending Java exception; returns whether there was one. *>
fn bool Jni.failed(&self)
{
	if (!self.fns().exception_check(self.env)) return false;
	self.fns().exception_clear(self.env);
	return true;
}

<* Null on failure. *>
fn JClass* Jni.find_class(&self, ZString name)
{
	JClass* cls = self.fns().find_class(self.env, name);
	return self.failed() ? null : cls;
}

<* Null if the method does not exist. *>
fn JMethodId* Jni.method(&self, JObject* obj, ZString name, ZString signature)
{
	if (!obj) return null;
	JClass* cls = self.fns().get_object_class(self.env, obj);
	defer self.delete_local(cls);
	JMethodId* method = self.fns().get_method_id(self.env, cls, name, signature);
	return self.failed() ? null : method;
}

<* A local reference, or null on failure. *>
fn JObject* Jni.call_object(&self, JObject* obj, ZString name, ZString signature, JValue* args = null)
{
	JMethodId* method = self.method(obj, name, signature);
	if (!method) return null;
	JObject* result = self.fns().call_object_method_a(self.env, obj, method, args);
	return self.failed() ? null : result;
}

fn JInt? Jni.call_int(&self, JObject* obj, ZString name, ZString signature, JValue* args = null)
{
	JMethodId* method = self.method(obj, name, signature);
	if (!method) return NOT_FOUND~;
	JInt result = self.fns().call_int_method_a(self.env, obj, method, args);
	if (self.failed()) return NOT_FOUND~;
	return result;
}

fn void Jni.call_void(&self, JObject* obj, ZString name, ZString signature, JValue* args = null)
{
	JMethodId* method = self.method(obj, name, signature);
	if (!method) return;
	self.fns().call_void_method_a(self.env, obj, method, args);
	self.failed();
}

fn JString* Jni.new_string(&self, ZString text) => self.fns().new_string_utf(self.env, text);

<* Null on failure. *>
fn JObjectArray* Jni.new_object_array(&self, JSize len, JClass* cls, JObject* initial)
{
	JObjectArray* array = self.fns().new_object_array(self.env, len, cls, initial);
	return self.failed() ? null : array;
}

/* Activity calls; UI thread only, where ANativeActivity.env is valid. */
module tuner::app::android @feat(ANDROID);

const ZString RECORD_AUDIO = "android.permission.RECORD_AUDIO";

fn bool has_mic_permission(ANativeActivity* activity)
{
	Jni jni             = { activity.env };
	JString* permission = jni.new_string(RECORD_AUDIO);
	defer jni.delete_local(permission);
	JValue[1] args = { { .l = permission } };
	JInt? granted  = jni.call_int(activity.clazz, "checkSelfPermission", "(Ljava/lang/String;)I", &args);
	return (granted ?? -1) == 0;
}

fn void request_mic_permission(ANativeActivity* activity)
{
	Jni jni             = { activity.env };
	JString* permission = jni.new_string(RECORD_AUDIO);
	defer jni.delete_local(permission);
	JClass* string_class = jni.find_class("java/lang/String");
	defer jni.delete_local(string_class);
	if (!string_class) return;
	JObjectArray* permissions = jni.new_object_array(1, string_class, permission);
	defer jni.delete_local(permissions);
	if (!permissions) return;
	JValue[2] args = { { .l = permissions }, { .i = 0 } };
	jni.call_void(activity.clazz, "requestPermissions", "([Ljava/lang/String;I)V", &args);
}

<* System bar insets in pixels: left, top, right, bottom. Zero before the window has insets. *>
fn float[<4>] system_bar_insets(ANativeActivity* activity)
{
	Jni jni         = { activity.env };
	JObject* window = jni.call_object(activity.clazz, "getWindow", "()Landroid/view/Window;");
	defer jni.delete_local(window);
	JObject* decor = jni.call_object(window, "getDecorView", "()Landroid/view/View;");
	defer jni.delete_local(decor);
	JObject* insets = jni.call_object(decor, "getRootWindowInsets", "()Landroid/view/WindowInsets;");
	defer jni.delete_local(insets);
	if (!insets) return {};
	return {
		jni.call_int(insets, "getSystemWindowInsetLeft", "()I") ?? 0,
		jni.call_int(insets, "getSystemWindowInsetTop", "()I") ?? 0,
		jni.call_int(insets, "getSystemWindowInsetRight", "()I") ?? 0,
		jni.call_int(insets, "getSystemWindowInsetBottom", "()I") ?? 0,
	};
}
