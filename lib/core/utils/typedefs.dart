import 'package:dartz/dartz.dart';
import 'package:manufex/core/error/failures.dart';

typedef ResultFuture<T> = Future<Either<Failure, T>>;
