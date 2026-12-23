// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'incoming_share.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RawIncomingShare {

 int get v; String get kind; IncomingShareId get id; DateTime get receivedAt; IncomingShareSource get source; String get text;/// nativeが保留している画像の場所
 String? get imagePath;/// nativeが画像を保留できなかった理由
 SharedImageFailure? get imageError;
/// Create a copy of RawIncomingShare
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RawIncomingShareCopyWith<RawIncomingShare> get copyWith => _$RawIncomingShareCopyWithImpl<RawIncomingShare>(this as RawIncomingShare, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RawIncomingShare;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RawIncomingShare&&(identical(other.v, _this.v) || other.v == _this.v)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.receivedAt, _this.receivedAt) || other.receivedAt == _this.receivedAt)&&(identical(other.source, _this.source) || other.source == _this.source)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.imagePath, _this.imagePath) || other.imagePath == _this.imagePath)&&(identical(other.imageError, _this.imageError) || other.imageError == _this.imageError));
}


@override
int get hashCode {
  final _this = this as RawIncomingShare;
  return Object.hash(runtimeType,_this.v,_this.kind,_this.id,_this.receivedAt,_this.source,_this.text,_this.imagePath,_this.imageError);
}



}

/// @nodoc
abstract mixin class $RawIncomingShareCopyWith<$Res>  {
  factory $RawIncomingShareCopyWith(RawIncomingShare value, $Res Function(RawIncomingShare) _then) = _$RawIncomingShareCopyWithImpl;
@useResult
$Res call({
 int v, String kind, IncomingShareId id, DateTime receivedAt, IncomingShareSource source, String text, String? imagePath, SharedImageFailure? imageError
});




}
/// @nodoc
class _$RawIncomingShareCopyWithImpl<$Res>
    implements $RawIncomingShareCopyWith<$Res> {
  _$RawIncomingShareCopyWithImpl(this._self, this._then);

  final RawIncomingShare _self;
  final $Res Function(RawIncomingShare) _then;

/// Create a copy of RawIncomingShare
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? v = null,Object? kind = null,Object? id = null,Object? receivedAt = null,Object? source = null,Object? text = null,Object? imagePath = freezed,Object? imageError = freezed,}) {
  return _then(RawIncomingShare(
v: null == v ? _self.v : v // ignore: cast_nullable_to_non_nullable
as int,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as IncomingShareId,receivedAt: null == receivedAt ? _self.receivedAt : receivedAt // ignore: cast_nullable_to_non_nullable
as DateTime,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as IncomingShareSource,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,imagePath: freezed == imagePath ? _self.imagePath : imagePath // ignore: cast_nullable_to_non_nullable
as String?,imageError: freezed == imageError ? _self.imageError : imageError // ignore: cast_nullable_to_non_nullable
as SharedImageFailure?,
  ));
}

}


/// Adds pattern-matching-related methods to [RawIncomingShare].
extension RawIncomingSharePatterns on RawIncomingShare {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RawIncomingShare value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RawIncomingShare() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RawIncomingShare value)  $default,){
final _that = this;
switch (_that) {
case _RawIncomingShare():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RawIncomingShare value)?  $default,){
final _that = this;
switch (_that) {
case _RawIncomingShare() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int v,  String kind,  IncomingShareId id,  DateTime receivedAt,  IncomingShareSource source,  String text,  String? imagePath,  SharedImageFailure? imageError)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RawIncomingShare() when $default != null:
return $default(_that.v,_that.kind,_that.id,_that.receivedAt,_that.source,_that.text,_that.imagePath,_that.imageError);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int v,  String kind,  IncomingShareId id,  DateTime receivedAt,  IncomingShareSource source,  String text,  String? imagePath,  SharedImageFailure? imageError)  $default,) {final _that = this;
switch (_that) {
case _RawIncomingShare():
return $default(_that.v,_that.kind,_that.id,_that.receivedAt,_that.source,_that.text,_that.imagePath,_that.imageError);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int v,  String kind,  IncomingShareId id,  DateTime receivedAt,  IncomingShareSource source,  String text,  String? imagePath,  SharedImageFailure? imageError)?  $default,) {final _that = this;
switch (_that) {
case _RawIncomingShare() when $default != null:
return $default(_that.v,_that.kind,_that.id,_that.receivedAt,_that.source,_that.text,_that.imagePath,_that.imageError);case _:
  return null;

}
}

}

/// @nodoc


class _RawIncomingShare extends RawIncomingShare {
  const _RawIncomingShare({required this.v, required this.kind, required this.id, required this.receivedAt, required this.source, required this.text, this.imagePath, this.imageError}): super._();
  

@override final  int v;
@override final  String kind;
@override final  IncomingShareId id;
@override final  DateTime receivedAt;
@override final  IncomingShareSource source;
@override final  String text;
/// nativeが保留している画像の場所
@override final  String? imagePath;
/// nativeが画像を保留できなかった理由
@override final  SharedImageFailure? imageError;

/// Create a copy of RawIncomingShare
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RawIncomingShareCopyWith<_RawIncomingShare> get copyWith => __$RawIncomingShareCopyWithImpl<_RawIncomingShare>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RawIncomingShare&&(identical(other.v, v) || other.v == v)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.id, id) || other.id == id)&&(identical(other.receivedAt, receivedAt) || other.receivedAt == receivedAt)&&(identical(other.source, source) || other.source == source)&&(identical(other.text, text) || other.text == text)&&(identical(other.imagePath, imagePath) || other.imagePath == imagePath)&&(identical(other.imageError, imageError) || other.imageError == imageError));
}


@override
int get hashCode {
    return Object.hash(runtimeType,v,kind,id,receivedAt,source,text,imagePath,imageError);
}



}

/// @nodoc
abstract mixin class _$RawIncomingShareCopyWith<$Res> implements $RawIncomingShareCopyWith<$Res> {
  factory _$RawIncomingShareCopyWith(_RawIncomingShare value, $Res Function(_RawIncomingShare) _then) = __$RawIncomingShareCopyWithImpl;
@override @useResult
$Res call({
 int v, String kind, IncomingShareId id, DateTime receivedAt, IncomingShareSource source, String text, String? imagePath, SharedImageFailure? imageError
});




}
/// @nodoc
class __$RawIncomingShareCopyWithImpl<$Res>
    implements _$RawIncomingShareCopyWith<$Res> {
  __$RawIncomingShareCopyWithImpl(this._self, this._then);

  final _RawIncomingShare _self;
  final $Res Function(_RawIncomingShare) _then;

/// Create a copy of RawIncomingShare
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? v = null,Object? kind = null,Object? id = null,Object? receivedAt = null,Object? source = null,Object? text = null,Object? imagePath = freezed,Object? imageError = freezed,}) {
  return _then(_RawIncomingShare(
v: null == v ? _self.v : v // ignore: cast_nullable_to_non_nullable
as int,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as IncomingShareId,receivedAt: null == receivedAt ? _self.receivedAt : receivedAt // ignore: cast_nullable_to_non_nullable
as DateTime,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as IncomingShareSource,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,imagePath: freezed == imagePath ? _self.imagePath : imagePath // ignore: cast_nullable_to_non_nullable
as String?,imageError: freezed == imageError ? _self.imageError : imageError // ignore: cast_nullable_to_non_nullable
as SharedImageFailure?,
  ));
}


}

/// @nodoc
mixin _$IncomingShare {

 IncomingShareId get id; DateTime get receivedAt; IncomingShareSource get source; Uri? get url; SharedImage? get image;
/// Create a copy of IncomingShare
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IncomingShareCopyWith<IncomingShare> get copyWith => _$IncomingShareCopyWithImpl<IncomingShare>(this as IncomingShare, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as IncomingShare;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is IncomingShare&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.receivedAt, _this.receivedAt) || other.receivedAt == _this.receivedAt)&&(identical(other.source, _this.source) || other.source == _this.source)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.image, _this.image) || other.image == _this.image));
}


@override
int get hashCode {
  final _this = this as IncomingShare;
  return Object.hash(runtimeType,_this.id,_this.receivedAt,_this.source,_this.url,_this.image);
}



}

/// @nodoc
abstract mixin class $IncomingShareCopyWith<$Res>  {
  factory $IncomingShareCopyWith(IncomingShare value, $Res Function(IncomingShare) _then) = _$IncomingShareCopyWithImpl;
@useResult
$Res call({
 IncomingShareId id, DateTime receivedAt, IncomingShareSource source, Uri? url, SharedImage? image
});




}
/// @nodoc
class _$IncomingShareCopyWithImpl<$Res>
    implements $IncomingShareCopyWith<$Res> {
  _$IncomingShareCopyWithImpl(this._self, this._then);

  final IncomingShare _self;
  final $Res Function(IncomingShare) _then;

/// Create a copy of IncomingShare
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? receivedAt = null,Object? source = null,Object? url = freezed,Object? image = freezed,}) {
  return _then(IncomingShare(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as IncomingShareId,receivedAt: null == receivedAt ? _self.receivedAt : receivedAt // ignore: cast_nullable_to_non_nullable
as DateTime,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as IncomingShareSource,url: freezed == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as Uri?,image: freezed == image ? _self.image : image // ignore: cast_nullable_to_non_nullable
as SharedImage?,
  ));
}

}


/// Adds pattern-matching-related methods to [IncomingShare].
extension IncomingSharePatterns on IncomingShare {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _IncomingShare value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _IncomingShare() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _IncomingShare value)  $default,){
final _that = this;
switch (_that) {
case _IncomingShare():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _IncomingShare value)?  $default,){
final _that = this;
switch (_that) {
case _IncomingShare() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( IncomingShareId id,  DateTime receivedAt,  IncomingShareSource source,  Uri? url,  SharedImage? image)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _IncomingShare() when $default != null:
return $default(_that.id,_that.receivedAt,_that.source,_that.url,_that.image);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( IncomingShareId id,  DateTime receivedAt,  IncomingShareSource source,  Uri? url,  SharedImage? image)  $default,) {final _that = this;
switch (_that) {
case _IncomingShare():
return $default(_that.id,_that.receivedAt,_that.source,_that.url,_that.image);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( IncomingShareId id,  DateTime receivedAt,  IncomingShareSource source,  Uri? url,  SharedImage? image)?  $default,) {final _that = this;
switch (_that) {
case _IncomingShare() when $default != null:
return $default(_that.id,_that.receivedAt,_that.source,_that.url,_that.image);case _:
  return null;

}
}

}

/// @nodoc


class _IncomingShare extends IncomingShare {
  const _IncomingShare({required this.id, required this.receivedAt, required this.source, this.url, this.image}): assert(url != null || image != null),super._();
  

@override final  IncomingShareId id;
@override final  DateTime receivedAt;
@override final  IncomingShareSource source;
@override final  Uri? url;
@override final  SharedImage? image;

/// Create a copy of IncomingShare
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$IncomingShareCopyWith<_IncomingShare> get copyWith => __$IncomingShareCopyWithImpl<_IncomingShare>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _IncomingShare&&(identical(other.id, id) || other.id == id)&&(identical(other.receivedAt, receivedAt) || other.receivedAt == receivedAt)&&(identical(other.source, source) || other.source == source)&&(identical(other.url, url) || other.url == url)&&(identical(other.image, image) || other.image == image));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,receivedAt,source,url,image);
}



}

/// @nodoc
abstract mixin class _$IncomingShareCopyWith<$Res> implements $IncomingShareCopyWith<$Res> {
  factory _$IncomingShareCopyWith(_IncomingShare value, $Res Function(_IncomingShare) _then) = __$IncomingShareCopyWithImpl;
@override @useResult
$Res call({
 IncomingShareId id, DateTime receivedAt, IncomingShareSource source, Uri? url, SharedImage? image
});




}
/// @nodoc
class __$IncomingShareCopyWithImpl<$Res>
    implements _$IncomingShareCopyWith<$Res> {
  __$IncomingShareCopyWithImpl(this._self, this._then);

  final _IncomingShare _self;
  final $Res Function(_IncomingShare) _then;

/// Create a copy of IncomingShare
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? receivedAt = null,Object? source = null,Object? url = freezed,Object? image = freezed,}) {
  return _then(_IncomingShare(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as IncomingShareId,receivedAt: null == receivedAt ? _self.receivedAt : receivedAt // ignore: cast_nullable_to_non_nullable
as DateTime,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as IncomingShareSource,url: freezed == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as Uri?,image: freezed == image ? _self.image : image // ignore: cast_nullable_to_non_nullable
as SharedImage?,
  ));
}


}

// dart format on
