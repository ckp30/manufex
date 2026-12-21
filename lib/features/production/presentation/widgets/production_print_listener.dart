import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/core/printer/bluetooth_label_printer.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:manufex/features/production/domain/entities/production_session.dart';
import 'package:manufex/features/production/presentation/bloc/production_bloc.dart';
import 'package:manufex/features/production/presentation/bloc/production_event.dart';
import 'package:manufex/features/production/presentation/bloc/production_state.dart';

class ProductionPrintListener extends StatefulWidget {
  const ProductionPrintListener({
    required this.printer,
    required this.child,
    super.key,
  });

  final BoxLabelPrinter printer;
  final Widget child;

  @override
  State<ProductionPrintListener> createState() =>
      _ProductionPrintListenerState();
}

class _ProductionPrintListenerState extends State<ProductionPrintListener> {
  var _bannerToken = 0;
  final _sentBoxes = <String>{};

  bool get _canUsePrinter {
    final authState = context.read<AuthBloc>().state;
    final role = authState is AuthAuthenticated ? authState.user.role : null;
    return role != UserRole.waterSpider;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bloc = context.read<ProductionBloc>();
      if (bloc.state is ProductionInitial || bloc.state is ProductionFailure) {
        bloc.add(const ProductionStarted());
      } else {
        bloc.add(const ProductionFloorRefreshed());
      }
      if (_canUsePrinter) {
        // Delay lets debug service attach before Android Bluetooth permission UI.
        Future<void>.delayed(const Duration(seconds: 1), () {
          if (!mounted) return;
          context.read<ProductionBloc>().add(
            const ProductionPrinterSyncRequested(),
          );
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ProductionBloc, ProductionState>(
      listenWhen: (previous, current) {
        if (current is ProductionBoxFull) return true;
        final banner = current.view?.banner;
        final token = current.view?.bannerToken;
        return banner != null && token != previous.view?.bannerToken;
      },
      listener: (context, state) {
        if (state is ProductionBoxFull) {
          _print(context, state.label);
        }
        final view = state.view;
        final banner = view?.banner;
        final token = view?.bannerToken;
        if (banner != null && token != null && token != _bannerToken) {
          _bannerToken = token;
          _showMessage(context, AppStrings.of(context).phrase(banner));
        }
      },
      child: widget.child,
    );
  }

  void _print(BuildContext context, ProductionLabel label) {
    if (!_canUsePrinter) return;
    if (!_sentBoxes.add(label.boxId)) return;
    final bloc = context.read<ProductionBloc>();
    unawaited(_send(label, bloc));
  }

  Future<void> _send(ProductionLabel label, ProductionBloc bloc) async {
    try {
      await widget.printer.printLabel(label);
      if (!mounted) return;
      _showMessage(
        context,
        AppStrings.of(context)
            .labelPrinted(label.boxNumber, label.woNumber, label.quantity),
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage(context, '$error');
    }
    if (!mounted) return;
    bloc.add(const ProductionPrinterSyncRequested());
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
      );
  }
}
