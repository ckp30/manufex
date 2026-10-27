import 'dart:async';

import 'package:flutter/material.dart';
import 'package:genui/genui.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_stock_service.dart';
import 'package:manufex/features/warehouse/domain/warehouse_item_lookup.dart';
import 'package:manufex/features/warehouse/genui/gemini_config.dart';
import 'package:manufex/features/warehouse/genui/warehouse_stock_catalog.dart';
import 'package:manufex/features/warehouse/presentation/warehouse_item_explanation.dart';

/// Searches warehouse stock. GenUI calls the box ids and explains what they hold.
class WarehouseSearchPanel extends StatefulWidget {
  const WarehouseSearchPanel({required this.stock, super.key});

  final WarehouseStockService stock;

  @override
  State<WarehouseSearchPanel> createState() => _WarehouseSearchPanelState();
}

class _WarehouseSearchPanelState extends State<WarehouseSearchPanel> {
  final _query = TextEditingController();
  late final Catalog _catalog = warehouseStockCatalog(widget.stock);
  late final SurfaceController _surfaces = SurfaceController(
    catalogs: [_catalog],
  );
  late final A2uiTransportAdapter _transport = A2uiTransportAdapter(
    onSend: _send,
  );
  late final Conversation _conversation = Conversation(
    controller: _surfaces,
    transport: _transport,
  );
  StreamSubscription<ConversationEvent>? _events;
  final _shown = <String>{};
  var _searched = false;
  List<WarehouseItemStock> _items = const [];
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
    _query.dispose();
    _conversation.dispose();
    _transport.dispose();
    _surfaces.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _query.text.trim();
    if (text.isEmpty || _conversation.state.value.isWaiting) return;
    final items = widget.stock.explain(text);
    setState(() {
      _shown.addAll(_conversation.state.value.surfaces);
      _searched = true;
      _items = items;
      _error = null;
    });
    if (!GeminiConfig.isConfigured) return;
    try {
      await _conversation.sendRequest(ChatMessage.user(_prompt(text, items)));
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    }
  }

  String _prompt(String query, List<WarehouseItemStock> items) {
    final text = AppStrings.of(context);
    final language = text.indonesian ? 'Indonesian' : 'English';
    final lines = items.isEmpty
        ? 'No box holds this item.'
        : items
              .map((item) {
                final boxes = item.boxes
                    .map((box) => '- boxId: ${box.boxId}')
                    .join('\n');
                return '''
Product: ${item.productName}
$boxes''';
              })
              .join('\n');
    return '''
Search: $query
Write any visible words in $language.

Verified boxes. Copy query and every box id. Do not add, drop, or invent an id.
query: $query
$lines
''';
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
You answer a warehouse item search. Create one surface.
Its root is a Column whose only child is WarehouseStock.
WarehouseStock.query is the search text, copied exactly.
WarehouseStock.boxIds lists every box id from the user message, and no others.
Do not write a quantity, a box count, or a box code. WarehouseStock reads each box id and explains the stock.
''',
          ],
        ).systemPromptJoined(),
      ),
    );
    final stream = model.generateContentStream([Content.text(message.text)]);
    await for (final chunk in stream) {
      final text = chunk.text;
      if (text != null && text.isNotEmpty) _transport.addChunk(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return Material(
      color: AppColors.surface.withValues(alpha: 0.92),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              text.warehouseSearch,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 10),
            ValueListenableBuilder<ConversationState>(
              valueListenable: _conversation.state,
              builder: (context, state, _) {
                return TextField(
                  controller: _query,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    hintText: text.warehouseSearchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: state.isWaiting
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : IconButton(
                            tooltip: text.warehouseSearchAction,
                            onPressed: _submit,
                            icon: const Icon(Icons.arrow_forward_rounded),
                          ),
                  ),
                );
              },
            ),
            ValueListenableBuilder<ConversationState>(
              valueListenable: _conversation.state,
              builder: (context, state, _) {
                if (!state.isWaiting) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    text.warehouseSearchWaiting,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                );
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: AppColors.rose)),
            ],
            ValueListenableBuilder<ConversationState>(
              valueListenable: _conversation.state,
              builder: (context, state, _) {
                final fresh = [
                  for (final id in state.surfaces)
                    if (!_shown.contains(id)) id,
                ];
                if (fresh.isNotEmpty) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Surface(
                      surfaceContext: _surfaces.contextFor(fresh.last),
                    ),
                  );
                }
                if (!_searched) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: WarehouseItemExplanation(items: _items),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
