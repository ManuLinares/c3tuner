// Partly generated with https://github.com/c3lang/c3ls/ bindgen.
// The JNI of the NDK's jni.h. Handles are opaque types; subtypes convert implicitly to their parent.
module tuner::app::android::jni @feat(ANDROID);

alias JBoolean = char;
alias JByte = ichar;
alias JChar = ushort;
alias JShort = short;
alias JInt = CInt;
alias JLong = long;
alias JFloat = float;
alias JDouble = double;
alias JSize = JInt;

const JBoolean FALSE = 0;
const JBoolean TRUE  = 1;

typedef JObject = void;
typedef JClass = inline JObject;
typedef JString = inline JObject;
typedef JThrowable = inline JObject;
typedef JWeak = inline JObject;
typedef JArray = inline JObject;
typedef JObjectArray = inline JArray;
typedef JBooleanArray = inline JArray;
typedef JByteArray = inline JArray;
typedef JCharArray = inline JArray;
typedef JShortArray = inline JArray;
typedef JIntArray = inline JArray;
typedef JLongArray = inline JArray;
typedef JFloatArray = inline JArray;
typedef JDoubleArray = inline JArray;
typedef JFieldId = void;
typedef JMethodId = void;
<* A C `va_list`; the stdlib has no CVaList for Android AArch64. *>
typedef JVaList = void;

union JValue
{
	JBoolean z;
	JByte b;
	JChar c;
	JShort s;
	JInt i;
	JLong j;
	JFloat f;
	JDouble d;
	JObject* l;
}

constdef JniResult : JInt
{
	OK        = 0,
	ERR       = -1,
	EDETACHED = -2,
	EVERSION  = -3,
	ENOMEM    = -4,
	EEXIST    = -5,
	EINVAL    = -6,
}

constdef JniVersion : JInt
{
	V1_1 = 0x00010001,
	V1_2 = 0x00010002,
	V1_4 = 0x00010004,
	V1_6 = 0x00010006,
}

<* Mode of Release<Type>ArrayElements and ReleasePrimitiveArrayCritical. *>
constdef ReleaseMode : JInt
{
	COPY_BACK = 0,
	COMMIT    = 1,
	ABORT     = 2,
}

enum JObjectRefType : JInt
{
	INVALID,
	LOCAL,
	GLOBAL,
	WEAK_GLOBAL,
}

struct JniNativeMethod
{
	ZString name;
	ZString signature;
	void* fn_ptr;
}

alias JniEnv = JniNativeInterface*;
alias JavaVm = JniInvokeInterface*;

alias GetVersionFn = fn JniVersion(JniEnv*);
alias DefineClassFn = fn JClass* (JniEnv*, ZString, JObject*, JByte*, JSize);
alias FindClassFn = fn JClass* (JniEnv*, ZString);
alias FromReflectedMethodFn = fn JMethodId* (JniEnv*, JObject*);
alias FromReflectedFieldFn = fn JFieldId* (JniEnv*, JObject*);
alias ToReflectedMethodFn = fn JObject* (JniEnv*, JClass*, JMethodId*, JBoolean);
alias GetSuperclassFn = fn JClass* (JniEnv*, JClass*);
alias IsAssignableFromFn = fn JBoolean(JniEnv*, JClass*, JClass*);
alias ToReflectedFieldFn = fn JObject* (JniEnv*, JClass*, JFieldId*, JBoolean);
alias ThrowFn = fn JniResult(JniEnv*, JThrowable*);
alias ThrowNewFn = fn JniResult(JniEnv*, JClass*, ZString);
alias ExceptionOccurredFn = fn JThrowable* (JniEnv*);
alias ExceptionDescribeFn = fn void(JniEnv*);
alias ExceptionClearFn = fn void(JniEnv*);
alias FatalErrorFn = fn void(JniEnv*, ZString);
alias PushLocalFrameFn = fn JniResult(JniEnv*, JInt);
alias PopLocalFrameFn = fn JObject* (JniEnv*, JObject*);
alias NewGlobalRefFn = fn JObject* (JniEnv*, JObject*);
alias DeleteGlobalRefFn = fn void(JniEnv*, JObject*);
alias DeleteLocalRefFn = fn void(JniEnv*, JObject*);
alias IsSameObjectFn = fn JBoolean(JniEnv*, JObject*, JObject*);
alias NewLocalRefFn = fn JObject* (JniEnv*, JObject*);
alias EnsureLocalCapacityFn = fn JniResult(JniEnv*, JInt);
alias AllocObjectFn = fn JObject* (JniEnv*, JClass*);
alias NewObjectFn = fn JObject* (JniEnv*, JClass*, JMethodId*, ...);
alias NewObjectVFn = fn JObject* (JniEnv*, JClass*, JMethodId*, JVaList*);
alias NewObjectAFn = fn JObject* (JniEnv*, JClass*, JMethodId*, JValue*);
alias GetObjectClassFn = fn JClass* (JniEnv*, JObject*);
alias IsInstanceOfFn = fn JBoolean(JniEnv*, JObject*, JClass*);
alias GetMethodIDFn = fn JMethodId* (JniEnv*, JClass*, ZString, ZString);
alias CallObjectMethodFn = fn JObject* (JniEnv*, JObject*, JMethodId*, ...);
alias CallObjectMethodVFn = fn JObject* (JniEnv*, JObject*, JMethodId*, JVaList*);
alias CallObjectMethodAFn = fn JObject* (JniEnv*, JObject*, JMethodId*, JValue*);
alias CallBooleanMethodFn = fn JBoolean(JniEnv*, JObject*, JMethodId*, ...);
alias CallBooleanMethodVFn = fn JBoolean(JniEnv*, JObject*, JMethodId*, JVaList*);
alias CallBooleanMethodAFn = fn JBoolean(JniEnv*, JObject*, JMethodId*, JValue*);
alias CallByteMethodFn = fn JByte(JniEnv*, JObject*, JMethodId*, ...);
alias CallByteMethodVFn = fn JByte(JniEnv*, JObject*, JMethodId*, JVaList*);
alias CallByteMethodAFn = fn JByte(JniEnv*, JObject*, JMethodId*, JValue*);
alias CallCharMethodFn = fn JChar(JniEnv*, JObject*, JMethodId*, ...);
alias CallCharMethodVFn = fn JChar(JniEnv*, JObject*, JMethodId*, JVaList*);
alias CallCharMethodAFn = fn JChar(JniEnv*, JObject*, JMethodId*, JValue*);
alias CallShortMethodFn = fn JShort(JniEnv*, JObject*, JMethodId*, ...);
alias CallShortMethodVFn = fn JShort(JniEnv*, JObject*, JMethodId*, JVaList*);
alias CallShortMethodAFn = fn JShort(JniEnv*, JObject*, JMethodId*, JValue*);
alias CallIntMethodFn = fn JInt(JniEnv*, JObject*, JMethodId*, ...);
alias CallIntMethodVFn = fn JInt(JniEnv*, JObject*, JMethodId*, JVaList*);
alias CallIntMethodAFn = fn JInt(JniEnv*, JObject*, JMethodId*, JValue*);
alias CallLongMethodFn = fn JLong(JniEnv*, JObject*, JMethodId*, ...);
alias CallLongMethodVFn = fn JLong(JniEnv*, JObject*, JMethodId*, JVaList*);
alias CallLongMethodAFn = fn JLong(JniEnv*, JObject*, JMethodId*, JValue*);
alias CallFloatMethodFn = fn JFloat(JniEnv*, JObject*, JMethodId*, ...);
alias CallFloatMethodVFn = fn JFloat(JniEnv*, JObject*, JMethodId*, JVaList*);
alias CallFloatMethodAFn = fn JFloat(JniEnv*, JObject*, JMethodId*, JValue*);
alias CallDoubleMethodFn = fn JDouble(JniEnv*, JObject*, JMethodId*, ...);
alias CallDoubleMethodVFn = fn JDouble(JniEnv*, JObject*, JMethodId*, JVaList*);
alias CallDoubleMethodAFn = fn JDouble(JniEnv*, JObject*, JMethodId*, JValue*);
alias CallVoidMethodFn = fn void(JniEnv*, JObject*, JMethodId*, ...);
alias CallVoidMethodVFn = fn void(JniEnv*, JObject*, JMethodId*, JVaList*);
alias CallVoidMethodAFn = fn void(JniEnv*, JObject*, JMethodId*, JValue*);
alias CallNonvirtualObjectMethodFn = fn JObject* (JniEnv*, JObject*, JClass*, JMethodId*, ...);
alias CallNonvirtualObjectMethodVFn = fn JObject* (JniEnv*, JObject*, JClass*, JMethodId*, JVaList*);
alias CallNonvirtualObjectMethodAFn = fn JObject* (JniEnv*, JObject*, JClass*, JMethodId*, JValue*);
alias CallNonvirtualBooleanMethodFn = fn JBoolean(JniEnv*, JObject*, JClass*, JMethodId*, ...);
alias CallNonvirtualBooleanMethodVFn = fn JBoolean(JniEnv*, JObject*, JClass*, JMethodId*, JVaList*);
alias CallNonvirtualBooleanMethodAFn = fn JBoolean(JniEnv*, JObject*, JClass*, JMethodId*, JValue*);
alias CallNonvirtualByteMethodFn = fn JByte(JniEnv*, JObject*, JClass*, JMethodId*, ...);
alias CallNonvirtualByteMethodVFn = fn JByte(JniEnv*, JObject*, JClass*, JMethodId*, JVaList*);
alias CallNonvirtualByteMethodAFn = fn JByte(JniEnv*, JObject*, JClass*, JMethodId*, JValue*);
alias CallNonvirtualCharMethodFn = fn JChar(JniEnv*, JObject*, JClass*, JMethodId*, ...);
alias CallNonvirtualCharMethodVFn = fn JChar(JniEnv*, JObject*, JClass*, JMethodId*, JVaList*);
alias CallNonvirtualCharMethodAFn = fn JChar(JniEnv*, JObject*, JClass*, JMethodId*, JValue*);
alias CallNonvirtualShortMethodFn = fn JShort(JniEnv*, JObject*, JClass*, JMethodId*, ...);
alias CallNonvirtualShortMethodVFn = fn JShort(JniEnv*, JObject*, JClass*, JMethodId*, JVaList*);
alias CallNonvirtualShortMethodAFn = fn JShort(JniEnv*, JObject*, JClass*, JMethodId*, JValue*);
alias CallNonvirtualIntMethodFn = fn JInt(JniEnv*, JObject*, JClass*, JMethodId*, ...);
alias CallNonvirtualIntMethodVFn = fn JInt(JniEnv*, JObject*, JClass*, JMethodId*, JVaList*);
alias CallNonvirtualIntMethodAFn = fn JInt(JniEnv*, JObject*, JClass*, JMethodId*, JValue*);
alias CallNonvirtualLongMethodFn = fn JLong(JniEnv*, JObject*, JClass*, JMethodId*, ...);
alias CallNonvirtualLongMethodVFn = fn JLong(JniEnv*, JObject*, JClass*, JMethodId*, JVaList*);
alias CallNonvirtualLongMethodAFn = fn JLong(JniEnv*, JObject*, JClass*, JMethodId*, JValue*);
alias CallNonvirtualFloatMethodFn = fn JFloat(JniEnv*, JObject*, JClass*, JMethodId*, ...);
alias CallNonvirtualFloatMethodVFn = fn JFloat(JniEnv*, JObject*, JClass*, JMethodId*, JVaList*);
alias CallNonvirtualFloatMethodAFn = fn JFloat(JniEnv*, JObject*, JClass*, JMethodId*, JValue*);
alias CallNonvirtualDoubleMethodFn = fn JDouble(JniEnv*, JObject*, JClass*, JMethodId*, ...);
alias CallNonvirtualDoubleMethodVFn = fn JDouble(JniEnv*, JObject*, JClass*, JMethodId*, JVaList*);
alias CallNonvirtualDoubleMethodAFn = fn JDouble(JniEnv*, JObject*, JClass*, JMethodId*, JValue*);
alias CallNonvirtualVoidMethodFn = fn void(JniEnv*, JObject*, JClass*, JMethodId*, ...);
alias CallNonvirtualVoidMethodVFn = fn void(JniEnv*, JObject*, JClass*, JMethodId*, JVaList*);
alias CallNonvirtualVoidMethodAFn = fn void(JniEnv*, JObject*, JClass*, JMethodId*, JValue*);
alias GetFieldIDFn = fn JFieldId* (JniEnv*, JClass*, ZString, ZString);
alias GetObjectFieldFn = fn JObject* (JniEnv*, JObject*, JFieldId*);
alias GetBooleanFieldFn = fn JBoolean(JniEnv*, JObject*, JFieldId*);
alias GetByteFieldFn = fn JByte(JniEnv*, JObject*, JFieldId*);
alias GetCharFieldFn = fn JChar(JniEnv*, JObject*, JFieldId*);
alias GetShortFieldFn = fn JShort(JniEnv*, JObject*, JFieldId*);
alias GetIntFieldFn = fn JInt(JniEnv*, JObject*, JFieldId*);
alias GetLongFieldFn = fn JLong(JniEnv*, JObject*, JFieldId*);
alias GetFloatFieldFn = fn JFloat(JniEnv*, JObject*, JFieldId*);
alias GetDoubleFieldFn = fn JDouble(JniEnv*, JObject*, JFieldId*);
alias SetObjectFieldFn = fn void(JniEnv*, JObject*, JFieldId*, JObject*);
alias SetBooleanFieldFn = fn void(JniEnv*, JObject*, JFieldId*, JBoolean);
alias SetByteFieldFn = fn void(JniEnv*, JObject*, JFieldId*, JByte);
alias SetCharFieldFn = fn void(JniEnv*, JObject*, JFieldId*, JChar);
alias SetShortFieldFn = fn void(JniEnv*, JObject*, JFieldId*, JShort);
alias SetIntFieldFn = fn void(JniEnv*, JObject*, JFieldId*, JInt);
alias SetLongFieldFn = fn void(JniEnv*, JObject*, JFieldId*, JLong);
alias SetFloatFieldFn = fn void(JniEnv*, JObject*, JFieldId*, JFloat);
alias SetDoubleFieldFn = fn void(JniEnv*, JObject*, JFieldId*, JDouble);
alias GetStaticMethodIDFn = fn JMethodId* (JniEnv*, JClass*, ZString, ZString);
alias CallStaticObjectMethodFn = fn JObject* (JniEnv*, JClass*, JMethodId*, ...);
alias CallStaticObjectMethodVFn = fn JObject* (JniEnv*, JClass*, JMethodId*, JVaList*);
alias CallStaticObjectMethodAFn = fn JObject* (JniEnv*, JClass*, JMethodId*, JValue*);
alias CallStaticBooleanMethodFn = fn JBoolean(JniEnv*, JClass*, JMethodId*, ...);
alias CallStaticBooleanMethodVFn = fn JBoolean(JniEnv*, JClass*, JMethodId*, JVaList*);
alias CallStaticBooleanMethodAFn = fn JBoolean(JniEnv*, JClass*, JMethodId*, JValue*);
alias CallStaticByteMethodFn = fn JByte(JniEnv*, JClass*, JMethodId*, ...);
alias CallStaticByteMethodVFn = fn JByte(JniEnv*, JClass*, JMethodId*, JVaList*);
alias CallStaticByteMethodAFn = fn JByte(JniEnv*, JClass*, JMethodId*, JValue*);
alias CallStaticCharMethodFn = fn JChar(JniEnv*, JClass*, JMethodId*, ...);
alias CallStaticCharMethodVFn = fn JChar(JniEnv*, JClass*, JMethodId*, JVaList*);
alias CallStaticCharMethodAFn = fn JChar(JniEnv*, JClass*, JMethodId*, JValue*);
alias CallStaticShortMethodFn = fn JShort(JniEnv*, JClass*, JMethodId*, ...);
alias CallStaticShortMethodVFn = fn JShort(JniEnv*, JClass*, JMethodId*, JVaList*);
alias CallStaticShortMethodAFn = fn JShort(JniEnv*, JClass*, JMethodId*, JValue*);
alias CallStaticIntMethodFn = fn JInt(JniEnv*, JClass*, JMethodId*, ...);
alias CallStaticIntMethodVFn = fn JInt(JniEnv*, JClass*, JMethodId*, JVaList*);
alias CallStaticIntMethodAFn = fn JInt(JniEnv*, JClass*, JMethodId*, JValue*);
alias CallStaticLongMethodFn = fn JLong(JniEnv*, JClass*, JMethodId*, ...);
alias CallStaticLongMethodVFn = fn JLong(JniEnv*, JClass*, JMethodId*, JVaList*);
alias CallStaticLongMethodAFn = fn JLong(JniEnv*, JClass*, JMethodId*, JValue*);
alias CallStaticFloatMethodFn = fn JFloat(JniEnv*, JClass*, JMethodId*, ...);
alias CallStaticFloatMethodVFn = fn JFloat(JniEnv*, JClass*, JMethodId*, JVaList*);
alias CallStaticFloatMethodAFn = fn JFloat(JniEnv*, JClass*, JMethodId*, JValue*);
alias CallStaticDoubleMethodFn = fn JDouble(JniEnv*, JClass*, JMethodId*, ...);
alias CallStaticDoubleMethodVFn = fn JDouble(JniEnv*, JClass*, JMethodId*, JVaList*);
alias CallStaticDoubleMethodAFn = fn JDouble(JniEnv*, JClass*, JMethodId*, JValue*);
alias CallStaticVoidMethodFn = fn void(JniEnv*, JClass*, JMethodId*, ...);
alias CallStaticVoidMethodVFn = fn void(JniEnv*, JClass*, JMethodId*, JVaList*);
alias CallStaticVoidMethodAFn = fn void(JniEnv*, JClass*, JMethodId*, JValue*);
alias GetStaticFieldIDFn = fn JFieldId* (JniEnv*, JClass*, ZString, ZString);
alias GetStaticObjectFieldFn = fn JObject* (JniEnv*, JClass*, JFieldId*);
alias GetStaticBooleanFieldFn = fn JBoolean(JniEnv*, JClass*, JFieldId*);
alias GetStaticByteFieldFn = fn JByte(JniEnv*, JClass*, JFieldId*);
alias GetStaticCharFieldFn = fn JChar(JniEnv*, JClass*, JFieldId*);
alias GetStaticShortFieldFn = fn JShort(JniEnv*, JClass*, JFieldId*);
alias GetStaticIntFieldFn = fn JInt(JniEnv*, JClass*, JFieldId*);
alias GetStaticLongFieldFn = fn JLong(JniEnv*, JClass*, JFieldId*);
alias GetStaticFloatFieldFn = fn JFloat(JniEnv*, JClass*, JFieldId*);
alias GetStaticDoubleFieldFn = fn JDouble(JniEnv*, JClass*, JFieldId*);
alias SetStaticObjectFieldFn = fn void(JniEnv*, JClass*, JFieldId*, JObject*);
alias SetStaticBooleanFieldFn = fn void(JniEnv*, JClass*, JFieldId*, JBoolean);
alias SetStaticByteFieldFn = fn void(JniEnv*, JClass*, JFieldId*, JByte);
alias SetStaticCharFieldFn = fn void(JniEnv*, JClass*, JFieldId*, JChar);
alias SetStaticShortFieldFn = fn void(JniEnv*, JClass*, JFieldId*, JShort);
alias SetStaticIntFieldFn = fn void(JniEnv*, JClass*, JFieldId*, JInt);
alias SetStaticLongFieldFn = fn void(JniEnv*, JClass*, JFieldId*, JLong);
alias SetStaticFloatFieldFn = fn void(JniEnv*, JClass*, JFieldId*, JFloat);
alias SetStaticDoubleFieldFn = fn void(JniEnv*, JClass*, JFieldId*, JDouble);
alias NewStringFn = fn JString* (JniEnv*, JChar*, JSize);
alias GetStringLengthFn = fn JSize(JniEnv*, JString*);
alias GetStringCharsFn = fn JChar* (JniEnv*, JString*, JBoolean*);
alias ReleaseStringCharsFn = fn void(JniEnv*, JString*, JChar*);
alias NewStringUTFFn = fn JString* (JniEnv*, ZString);
alias GetStringUTFLengthFn = fn JSize(JniEnv*, JString*);
alias GetStringUTFCharsFn = fn ZString(JniEnv*, JString*, JBoolean*);
alias ReleaseStringUTFCharsFn = fn void(JniEnv*, JString*, ZString);
alias GetArrayLengthFn = fn JSize(JniEnv*, JArray*);
alias NewObjectArrayFn = fn JObjectArray* (JniEnv*, JSize, JClass*, JObject*);
alias GetObjectArrayElementFn = fn JObject* (JniEnv*, JObjectArray*, JSize);
alias SetObjectArrayElementFn = fn void(JniEnv*, JObjectArray*, JSize, JObject*);
alias NewBooleanArrayFn = fn JBooleanArray* (JniEnv*, JSize);
alias NewByteArrayFn = fn JByteArray* (JniEnv*, JSize);
alias NewCharArrayFn = fn JCharArray* (JniEnv*, JSize);
alias NewShortArrayFn = fn JShortArray* (JniEnv*, JSize);
alias NewIntArrayFn = fn JIntArray* (JniEnv*, JSize);
alias NewLongArrayFn = fn JLongArray* (JniEnv*, JSize);
alias NewFloatArrayFn = fn JFloatArray* (JniEnv*, JSize);
alias NewDoubleArrayFn = fn JDoubleArray* (JniEnv*, JSize);
alias GetBooleanArrayElementsFn = fn JBoolean* (JniEnv*, JBooleanArray*, JBoolean*);
alias GetByteArrayElementsFn = fn JByte* (JniEnv*, JByteArray*, JBoolean*);
alias GetCharArrayElementsFn = fn JChar* (JniEnv*, JCharArray*, JBoolean*);
alias GetShortArrayElementsFn = fn JShort* (JniEnv*, JShortArray*, JBoolean*);
alias GetIntArrayElementsFn = fn JInt* (JniEnv*, JIntArray*, JBoolean*);
alias GetLongArrayElementsFn = fn JLong* (JniEnv*, JLongArray*, JBoolean*);
alias GetFloatArrayElementsFn = fn JFloat* (JniEnv*, JFloatArray*, JBoolean*);
alias GetDoubleArrayElementsFn = fn JDouble* (JniEnv*, JDoubleArray*, JBoolean*);
alias ReleaseBooleanArrayElementsFn = fn void(JniEnv*, JBooleanArray*, JBoolean*, ReleaseMode);
alias ReleaseByteArrayElementsFn = fn void(JniEnv*, JByteArray*, JByte*, ReleaseMode);
alias ReleaseCharArrayElementsFn = fn void(JniEnv*, JCharArray*, JChar*, ReleaseMode);
alias ReleaseShortArrayElementsFn = fn void(JniEnv*, JShortArray*, JShort*, ReleaseMode);
alias ReleaseIntArrayElementsFn = fn void(JniEnv*, JIntArray*, JInt*, ReleaseMode);
alias ReleaseLongArrayElementsFn = fn void(JniEnv*, JLongArray*, JLong*, ReleaseMode);
alias ReleaseFloatArrayElementsFn = fn void(JniEnv*, JFloatArray*, JFloat*, ReleaseMode);
alias ReleaseDoubleArrayElementsFn = fn void(JniEnv*, JDoubleArray*, JDouble*, ReleaseMode);
alias GetBooleanArrayRegionFn = fn void(JniEnv*, JBooleanArray*, JSize, JSize, JBoolean*);
alias GetByteArrayRegionFn = fn void(JniEnv*, JByteArray*, JSize, JSize, JByte*);
alias GetCharArrayRegionFn = fn void(JniEnv*, JCharArray*, JSize, JSize, JChar*);
alias GetShortArrayRegionFn = fn void(JniEnv*, JShortArray*, JSize, JSize, JShort*);
alias GetIntArrayRegionFn = fn void(JniEnv*, JIntArray*, JSize, JSize, JInt*);
alias GetLongArrayRegionFn = fn void(JniEnv*, JLongArray*, JSize, JSize, JLong*);
alias GetFloatArrayRegionFn = fn void(JniEnv*, JFloatArray*, JSize, JSize, JFloat*);
alias GetDoubleArrayRegionFn = fn void(JniEnv*, JDoubleArray*, JSize, JSize, JDouble*);
alias SetBooleanArrayRegionFn = fn void(JniEnv*, JBooleanArray*, JSize, JSize, JBoolean*);
alias SetByteArrayRegionFn = fn void(JniEnv*, JByteArray*, JSize, JSize, JByte*);
alias SetCharArrayRegionFn = fn void(JniEnv*, JCharArray*, JSize, JSize, JChar*);
alias SetShortArrayRegionFn = fn void(JniEnv*, JShortArray*, JSize, JSize, JShort*);
alias SetIntArrayRegionFn = fn void(JniEnv*, JIntArray*, JSize, JSize, JInt*);
alias SetLongArrayRegionFn = fn void(JniEnv*, JLongArray*, JSize, JSize, JLong*);
alias SetFloatArrayRegionFn = fn void(JniEnv*, JFloatArray*, JSize, JSize, JFloat*);
alias SetDoubleArrayRegionFn = fn void(JniEnv*, JDoubleArray*, JSize, JSize, JDouble*);
alias RegisterNativesFn = fn JniResult(JniEnv*, JClass*, JniNativeMethod*, JInt);
alias UnregisterNativesFn = fn JniResult(JniEnv*, JClass*);
alias MonitorEnterFn = fn JniResult(JniEnv*, JObject*);
alias MonitorExitFn = fn JniResult(JniEnv*, JObject*);
alias GetJavaVMFn = fn JniResult(JniEnv*, JavaVm**);
alias GetStringRegionFn = fn void(JniEnv*, JString*, JSize, JSize, JChar*);
alias GetStringUTFRegionFn = fn void(JniEnv*, JString*, JSize, JSize, char*);
alias GetPrimitiveArrayCriticalFn = fn void* (JniEnv*, JArray*, JBoolean*);
alias ReleasePrimitiveArrayCriticalFn = fn void(JniEnv*, JArray*, void*, ReleaseMode);
alias GetStringCriticalFn = fn JChar* (JniEnv*, JString*, JBoolean*);
alias ReleaseStringCriticalFn = fn void(JniEnv*, JString*, JChar*);
alias NewWeakGlobalRefFn = fn JWeak* (JniEnv*, JObject*);
alias DeleteWeakGlobalRefFn = fn void(JniEnv*, JWeak*);
alias ExceptionCheckFn = fn JBoolean(JniEnv*);
alias NewDirectByteBufferFn = fn JObject* (JniEnv*, void*, JLong);
alias GetDirectBufferAddressFn = fn void* (JniEnv*, JObject*);
alias GetDirectBufferCapacityFn = fn JLong(JniEnv*, JObject*);
alias GetObjectRefTypeFn = fn JObjectRefType(JniEnv*, JObject*);

alias DestroyJavaVMFn = fn JniResult(JavaVm*);
alias AttachCurrentThreadFn = fn JniResult(JavaVm*, JniEnv**, void*);
alias DetachCurrentThreadFn = fn JniResult(JavaVm*);
alias GetEnvFn = fn JniResult(JavaVm*, JniEnv**, JniVersion);
alias AttachCurrentThreadAsDaemonFn = fn JniResult(JavaVm*, JniEnv**, void*);

struct JniNativeInterface
{
	void*[4] reserved;
	GetVersionFn get_version;
	DefineClassFn define_class;
	FindClassFn find_class;
	FromReflectedMethodFn from_reflected_method;
	FromReflectedFieldFn from_reflected_field;
	ToReflectedMethodFn to_reflected_method;
	GetSuperclassFn get_superclass;
	IsAssignableFromFn is_assignable_from;
	ToReflectedFieldFn to_reflected_field;
	ThrowFn throw;
	ThrowNewFn throw_new;
	ExceptionOccurredFn exception_occurred;
	ExceptionDescribeFn exception_describe;
	ExceptionClearFn exception_clear;
	FatalErrorFn fatal_error;
	PushLocalFrameFn push_local_frame;
	PopLocalFrameFn pop_local_frame;
	NewGlobalRefFn new_global_ref;
	DeleteGlobalRefFn delete_global_ref;
	DeleteLocalRefFn delete_local_ref;
	IsSameObjectFn is_same_object;
	NewLocalRefFn new_local_ref;
	EnsureLocalCapacityFn ensure_local_capacity;
	AllocObjectFn alloc_object;
	NewObjectFn new_object;
	NewObjectVFn new_object_v;
	NewObjectAFn new_object_a;
	GetObjectClassFn get_object_class;
	IsInstanceOfFn is_instance_of;
	GetMethodIDFn get_method_id;
	CallObjectMethodFn call_object_method;
	CallObjectMethodVFn call_object_method_v;
	CallObjectMethodAFn call_object_method_a;
	CallBooleanMethodFn call_boolean_method;
	CallBooleanMethodVFn call_boolean_method_v;
	CallBooleanMethodAFn call_boolean_method_a;
	CallByteMethodFn call_byte_method;
	CallByteMethodVFn call_byte_method_v;
	CallByteMethodAFn call_byte_method_a;
	CallCharMethodFn call_char_method;
	CallCharMethodVFn call_char_method_v;
	CallCharMethodAFn call_char_method_a;
	CallShortMethodFn call_short_method;
	CallShortMethodVFn call_short_method_v;
	CallShortMethodAFn call_short_method_a;
	CallIntMethodFn call_int_method;
	CallIntMethodVFn call_int_method_v;
	CallIntMethodAFn call_int_method_a;
	CallLongMethodFn call_long_method;
	CallLongMethodVFn call_long_method_v;
	CallLongMethodAFn call_long_method_a;
	CallFloatMethodFn call_float_method;
	CallFloatMethodVFn call_float_method_v;
	CallFloatMethodAFn call_float_method_a;
	CallDoubleMethodFn call_double_method;
	CallDoubleMethodVFn call_double_method_v;
	CallDoubleMethodAFn call_double_method_a;
	CallVoidMethodFn call_void_method;
	CallVoidMethodVFn call_void_method_v;
	CallVoidMethodAFn call_void_method_a;
	CallNonvirtualObjectMethodFn call_nonvirtual_object_method;
	CallNonvirtualObjectMethodVFn call_nonvirtual_object_method_v;
	CallNonvirtualObjectMethodAFn call_nonvirtual_object_method_a;
	CallNonvirtualBooleanMethodFn call_nonvirtual_boolean_method;
	CallNonvirtualBooleanMethodVFn call_nonvirtual_boolean_method_v;
	CallNonvirtualBooleanMethodAFn call_nonvirtual_boolean_method_a;
	CallNonvirtualByteMethodFn call_nonvirtual_byte_method;
	CallNonvirtualByteMethodVFn call_nonvirtual_byte_method_v;
	CallNonvirtualByteMethodAFn call_nonvirtual_byte_method_a;
	CallNonvirtualCharMethodFn call_nonvirtual_char_method;
	CallNonvirtualCharMethodVFn call_nonvirtual_char_method_v;
	CallNonvirtualCharMethodAFn call_nonvirtual_char_method_a;
	CallNonvirtualShortMethodFn call_nonvirtual_short_method;
	CallNonvirtualShortMethodVFn call_nonvirtual_short_method_v;
	CallNonvirtualShortMethodAFn call_nonvirtual_short_method_a;
	CallNonvirtualIntMethodFn call_nonvirtual_int_method;
	CallNonvirtualIntMethodVFn call_nonvirtual_int_method_v;
	CallNonvirtualIntMethodAFn call_nonvirtual_int_method_a;
	CallNonvirtualLongMethodFn call_nonvirtual_long_method;
	CallNonvirtualLongMethodVFn call_nonvirtual_long_method_v;
	CallNonvirtualLongMethodAFn call_nonvirtual_long_method_a;
	CallNonvirtualFloatMethodFn call_nonvirtual_float_method;
	CallNonvirtualFloatMethodVFn call_nonvirtual_float_method_v;
	CallNonvirtualFloatMethodAFn call_nonvirtual_float_method_a;
	CallNonvirtualDoubleMethodFn call_nonvirtual_double_method;
	CallNonvirtualDoubleMethodVFn call_nonvirtual_double_method_v;
	CallNonvirtualDoubleMethodAFn call_nonvirtual_double_method_a;
	CallNonvirtualVoidMethodFn call_nonvirtual_void_method;
	CallNonvirtualVoidMethodVFn call_nonvirtual_void_method_v;
	CallNonvirtualVoidMethodAFn call_nonvirtual_void_method_a;
	GetFieldIDFn get_field_id;
	GetObjectFieldFn get_object_field;
	GetBooleanFieldFn get_boolean_field;
	GetByteFieldFn get_byte_field;
	GetCharFieldFn get_char_field;
	GetShortFieldFn get_short_field;
	GetIntFieldFn get_int_field;
	GetLongFieldFn get_long_field;
	GetFloatFieldFn get_float_field;
	GetDoubleFieldFn get_double_field;
	SetObjectFieldFn set_object_field;
	SetBooleanFieldFn set_boolean_field;
	SetByteFieldFn set_byte_field;
	SetCharFieldFn set_char_field;
	SetShortFieldFn set_short_field;
	SetIntFieldFn set_int_field;
	SetLongFieldFn set_long_field;
	SetFloatFieldFn set_float_field;
	SetDoubleFieldFn set_double_field;
	GetStaticMethodIDFn get_static_method_id;
	CallStaticObjectMethodFn call_static_object_method;
	CallStaticObjectMethodVFn call_static_object_method_v;
	CallStaticObjectMethodAFn call_static_object_method_a;
	CallStaticBooleanMethodFn call_static_boolean_method;
	CallStaticBooleanMethodVFn call_static_boolean_method_v;
	CallStaticBooleanMethodAFn call_static_boolean_method_a;
	CallStaticByteMethodFn call_static_byte_method;
	CallStaticByteMethodVFn call_static_byte_method_v;
	CallStaticByteMethodAFn call_static_byte_method_a;
	CallStaticCharMethodFn call_static_char_method;
	CallStaticCharMethodVFn call_static_char_method_v;
	CallStaticCharMethodAFn call_static_char_method_a;
	CallStaticShortMethodFn call_static_short_method;
	CallStaticShortMethodVFn call_static_short_method_v;
	CallStaticShortMethodAFn call_static_short_method_a;
	CallStaticIntMethodFn call_static_int_method;
	CallStaticIntMethodVFn call_static_int_method_v;
	CallStaticIntMethodAFn call_static_int_method_a;
	CallStaticLongMethodFn call_static_long_method;
	CallStaticLongMethodVFn call_static_long_method_v;
	CallStaticLongMethodAFn call_static_long_method_a;
	CallStaticFloatMethodFn call_static_float_method;
	CallStaticFloatMethodVFn call_static_float_method_v;
	CallStaticFloatMethodAFn call_static_float_method_a;
	CallStaticDoubleMethodFn call_static_double_method;
	CallStaticDoubleMethodVFn call_static_double_method_v;
	CallStaticDoubleMethodAFn call_static_double_method_a;
	CallStaticVoidMethodFn call_static_void_method;
	CallStaticVoidMethodVFn call_static_void_method_v;
	CallStaticVoidMethodAFn call_static_void_method_a;
	GetStaticFieldIDFn get_static_field_id;
	GetStaticObjectFieldFn get_static_object_field;
	GetStaticBooleanFieldFn get_static_boolean_field;
	GetStaticByteFieldFn get_static_byte_field;
	GetStaticCharFieldFn get_static_char_field;
	GetStaticShortFieldFn get_static_short_field;
	GetStaticIntFieldFn get_static_int_field;
	GetStaticLongFieldFn get_static_long_field;
	GetStaticFloatFieldFn get_static_float_field;
	GetStaticDoubleFieldFn get_static_double_field;
	SetStaticObjectFieldFn set_static_object_field;
	SetStaticBooleanFieldFn set_static_boolean_field;
	SetStaticByteFieldFn set_static_byte_field;
	SetStaticCharFieldFn set_static_char_field;
	SetStaticShortFieldFn set_static_short_field;
	SetStaticIntFieldFn set_static_int_field;
	SetStaticLongFieldFn set_static_long_field;
	SetStaticFloatFieldFn set_static_float_field;
	SetStaticDoubleFieldFn set_static_double_field;
	NewStringFn new_string;
	GetStringLengthFn get_string_length;
	GetStringCharsFn get_string_chars;
	ReleaseStringCharsFn release_string_chars;
	NewStringUTFFn new_string_utf;
	GetStringUTFLengthFn get_string_utf_length;
	GetStringUTFCharsFn get_string_utf_chars;
	ReleaseStringUTFCharsFn release_string_utf_chars;
	GetArrayLengthFn get_array_length;
	NewObjectArrayFn new_object_array;
	GetObjectArrayElementFn get_object_array_element;
	SetObjectArrayElementFn set_object_array_element;
	NewBooleanArrayFn new_boolean_array;
	NewByteArrayFn new_byte_array;
	NewCharArrayFn new_char_array;
	NewShortArrayFn new_short_array;
	NewIntArrayFn new_int_array;
	NewLongArrayFn new_long_array;
	NewFloatArrayFn new_float_array;
	NewDoubleArrayFn new_double_array;
	GetBooleanArrayElementsFn get_boolean_array_elements;
	GetByteArrayElementsFn get_byte_array_elements;
	GetCharArrayElementsFn get_char_array_elements;
	GetShortArrayElementsFn get_short_array_elements;
	GetIntArrayElementsFn get_int_array_elements;
	GetLongArrayElementsFn get_long_array_elements;
	GetFloatArrayElementsFn get_float_array_elements;
	GetDoubleArrayElementsFn get_double_array_elements;
	ReleaseBooleanArrayElementsFn release_boolean_array_elements;
	ReleaseByteArrayElementsFn release_byte_array_elements;
	ReleaseCharArrayElementsFn release_char_array_elements;
	ReleaseShortArrayElementsFn release_short_array_elements;
	ReleaseIntArrayElementsFn release_int_array_elements;
	ReleaseLongArrayElementsFn release_long_array_elements;
	ReleaseFloatArrayElementsFn release_float_array_elements;
	ReleaseDoubleArrayElementsFn release_double_array_elements;
	GetBooleanArrayRegionFn get_boolean_array_region;
	GetByteArrayRegionFn get_byte_array_region;
	GetCharArrayRegionFn get_char_array_region;
	GetShortArrayRegionFn get_short_array_region;
	GetIntArrayRegionFn get_int_array_region;
	GetLongArrayRegionFn get_long_array_region;
	GetFloatArrayRegionFn get_float_array_region;
	GetDoubleArrayRegionFn get_double_array_region;
	SetBooleanArrayRegionFn set_boolean_array_region;
	SetByteArrayRegionFn set_byte_array_region;
	SetCharArrayRegionFn set_char_array_region;
	SetShortArrayRegionFn set_short_array_region;
	SetIntArrayRegionFn set_int_array_region;
	SetLongArrayRegionFn set_long_array_region;
	SetFloatArrayRegionFn set_float_array_region;
	SetDoubleArrayRegionFn set_double_array_region;
	RegisterNativesFn register_natives;
	UnregisterNativesFn unregister_natives;
	MonitorEnterFn monitor_enter;
	MonitorExitFn monitor_exit;
	GetJavaVMFn get_java_vm;
	GetStringRegionFn get_string_region;
	GetStringUTFRegionFn get_string_utf_region;
	GetPrimitiveArrayCriticalFn get_primitive_array_critical;
	ReleasePrimitiveArrayCriticalFn release_primitive_array_critical;
	GetStringCriticalFn get_string_critical;
	ReleaseStringCriticalFn release_string_critical;
	NewWeakGlobalRefFn new_weak_global_ref;
	DeleteWeakGlobalRefFn delete_weak_global_ref;
	ExceptionCheckFn exception_check;
	NewDirectByteBufferFn new_direct_byte_buffer;
	GetDirectBufferAddressFn get_direct_buffer_address;
	GetDirectBufferCapacityFn get_direct_buffer_capacity;
	GetObjectRefTypeFn get_object_ref_type;
}

struct JniInvokeInterface
{
	void*[3] reserved;
	DestroyJavaVMFn destroy_java_vm;
	AttachCurrentThreadFn attach_current_thread;
	DetachCurrentThreadFn detach_current_thread;
	GetEnvFn get_env;
	AttachCurrentThreadAsDaemonFn attach_current_thread_as_daemon;
}

struct JavaVmAttachArgs
{
	JniVersion version;
	ZString name;
	JObject* group;
}

struct JavaVmOption
{
	ZString option_string;
	void* extra_info;
}

struct JavaVmInitArgs
{
	JniVersion version;
	JInt n_options;
	JavaVmOption* options;
	JBoolean ignore_unrecognized;
}

extern fn JniResult get_default_java_vm_init_args(JavaVmInitArgs* args) @cname("JNI_GetDefaultJavaVMInitArgs");
extern fn JniResult create_java_vm(JavaVm** vm, JniEnv** env, JavaVmInitArgs* args) @cname("JNI_CreateJavaVM");
extern fn JniResult get_created_java_vms(JavaVm** vms, JSize capacity, JSize* count) @cname("JNI_GetCreatedJavaVMs");
