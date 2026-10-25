import 'dart:async';

import 'package:flutter/material.dart';
import 'package:genui/genui.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/bom/genui/formula_catalog.dart';
import 'package:manufex/features/bom/genui/gemini_config.dart';
import 'package:manufex/features/bom/presentation/bom_copy.dart';
import 'package:manufex/features/catalog/data/services/catalog_service.dart';
import 'package:manufex/features/catalog/domain/entities/catalog_product.dart';
import 'package:manufex/features/production/data/services/work_order_admin_service.dart';

/// Asks Gemini to draft a formula surface. Quantities are checked locally.
class FormulaGenUiPanel extends StatefulWidget {
  const FormulaGenUiPanel({required this.directory, super.key});

  final BomDirectory directory;

  @override
  State<FormulaGenUiPanel> createState() => _FormulaGenUiPanelState();
}

class _FormulaGenUiPanelState extends State<FormulaGenUiPanel> {
  final _request = TextEditingController();
  late final Catalog _catalog = formulaCatalog(
    directory: widget.directory,
    products: _products,
  );
  late final SurfaceController _surfaces = SurfaceController(catalogs: [_catalog]);
  late final A2uiTransportAdapter _transport = A2uiTransportAdapter(
    onSend: _send,
  );
  late final Conversation _conversation = Conversation(
    controller: _surfaces,
    transport: _transport,
  );
  StreamSubscription<ConversationEvent>? _events;
  String? _error;

  @override
  void initState() {
    super.initState();
    _events = _conversation.events.listen((event) {
      if (event is ConversationError && mounted) {
        setState(() => _error = event.error.toString());
      }
    });
  }

  @override
  void dispose() {
    unawaited(_events?.cancel());
    _request.dispose();
    _conversation.dispose();
    _transport.dispose();
    _surfaces.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _request.text.trim();
    if (text.isEmpty || !GeminiConfig.isConfigured) return;
    setState(() => _error = null);
    await _conversation.sendRequest(ChatMessage.user(_prompt(text)));
  }

  List<CatalogProduct> _products() {
    if (!sl.isRegistered<CatalogService>()) return const [];
    return sl<CatalogService>().list();
  }

  String _prompt(String request) {
    final copy = BomCopy.of(context);
    final catalog = _products().take(60).map((product) {
      return '- ${product.name} · ${product.barcode}';
    });
    final stock = widget.directory.items().take(60).map((item) {
      final unit = _unitCode(item.baseUomId);
      final quantity = item.stock.format(decimalComma: copy.indonesian);
      return '- ${item.code} · ${item.name} · $quantity $unit';
    });
    final orders = _orders();
    final language = copy.indonesian ? 'Indonesian' : 'English';
    return '''
Catalog:
${catalog.join('\n')}

Material stock:
${stock.join('\n')}

Open targets:
${orders.join('\n')}

Write the visible text in $language.
$request
''';
  }

  List<String> _orders() {
    if (!sl.isRegistered<WorkOrderAdminService>()) return const [];
    return [
      for (final order in sl<WorkOrderAdminService>().list().take(40))
        '- ${order.woNumber} · ${order.productName} · ${order.targetQuantity}',
    ];
  }

  String _unitCode(String id) {
    for (final unit in widget.directory.units()) {
      if (unit.id == id) return unit.code;
    }
    return id;
  }

  Future<void> _send(ChatMessage message) async {
    final model = GenerativeModel(
      model: GeminiConfig.model,
      apiKey: GeminiConfig.apiKey,
      systemInstruction: Content.system(
        PromptBuilder.chat(
          catalog: _catalog,
          systemPromptFragments: const [
            '''
You present a production target. You do not calculate material needs.
Create one surface. Its root is a Column with a short Text summary and one FormulaPreview.
Put literal strings in FormulaPreview. Do not bind those fields to the data model.
parentName is a catalog product name from the user message.
targetQuantity is the work order or buyer purchase order quantity.
targetUnit is a unit code such as PCS, PASANG, KG, or L.
demand is exactly "work order" or "purchase order".
Do not invent recipe lines. FormulaPreview compares the existing formula with material stock.
''',
          ],
        ).systemPromptJoined(),
      ),
    );
    final stream = model.generateContentStream([
      Content.text(message.text),
    ]);
    await for (final chunk in stream) {
      final text = chunk.text;
      if (text != null && text.isNotEmpty) _transport.addChunk(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = BomCopy.of(context);
    final ready = GeminiConfig.isConfigured;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          copy.formulaAssist,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _request,
          enabled: ready,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(hintText: copy.formulaAssistHint),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 8),
        if (!ready)
          Text(
            copy.formulaAssistMissing,
            style: const TextStyle(color: AppColors.textMuted, height: 1.4),
          )
        else
          Align(
            alignment: Alignment.centerLeft,
            child: ValueListenableBuilder<ConversationState>(
              valueListenable: _conversation.state,
              builder: (context, state, _) {
                return FilledButton(
                  onPressed: state.isWaiting ? null : _submit,
                  child: Text(
                    state.isWaiting ? copy.formulaAssistWaiting : copy.formulaAssistSend,
                  ),
                );
              },
            ),
          ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: const TextStyle(color: AppColors.rose)),
        ],
        ValueListenableBuilder<ConversationState>(
          valueListenable: _conversation.state,
          builder: (context, state, _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final id in state.surfaces) ...[
                  const SizedBox(height: 12),
                  Surface(surfaceContext: _surfaces.contextFor(id)),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
