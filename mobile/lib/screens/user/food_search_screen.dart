import 'package:flutter/material.dart';

import '../../models/food_model.dart';
import '../../models/meal_log_model.dart';
import '../../navigation/app_routes.dart';
import '../../services/api_exception.dart';
import '../../services/notification_service.dart';
import '../../state/auth_controller.dart';

class FoodSearchScreen extends StatefulWidget {
  final AuthController authController;
  final String? initialMealType;
  final DateTime? logDate;
  final bool embedded;
  final VoidCallback? onMealAdded;

  const FoodSearchScreen({
    super.key,
    required this.authController,
    this.initialMealType,
    this.logDate,
    this.embedded = false,
    this.onMealAdded,
  });

  @override
  State<FoodSearchScreen> createState() => _FoodSearchScreenState();
}

class _FoodSearchScreenState extends State<FoodSearchScreen> {
  final _searchController = TextEditingController();
  bool _includeExternal = true;
  bool _loading = true;
  String? _error;
  List<FoodModel> _foods = const [];

  @override
  void initState() {
    super.initState();
    _loadFoods();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFoods([String? customQuery]) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await widget.authController.api.searchFoods(
        query: customQuery ?? _searchController.text,
        includeExternal: _includeExternal,
      );
      if (!mounted) return;
      setState(() => _foods = results);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isUnauthorized) {
        await _handleUnauthorized();
        return;
      }
      setState(() => _error = e.message);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _handleUnauthorized() async {
    await widget.authController.logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false);
  }

  Future<void> _openBarcodeDialog() async {
    final barcodeController = TextEditingController();
    final barcode = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Barkod ile Besin Ara'),
          content: TextField(
            controller: barcodeController,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Barkod Numarası',
              hintText: 'Örn: 8690504012345',
              prefixIcon: Icon(Icons.qr_code_scanner),
            ),
            onSubmitted: (v) => Navigator.pop(context, v.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, barcodeController.text.trim()),
              child: const Text('Ara'),
            ),
          ],
        );
      },
    );
    barcodeController.dispose();

    if (barcode == null || barcode.isEmpty) return;

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final food = await widget.authController.api.getFoodByBarcode(barcode);
      if (!mounted) return;
      setState(() => _foods = [food]);
      await _openAddMealSheet(food);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openAddMealSheet(FoodModel food) async {
    String selectedMealType = widget.initialMealType ?? MealTypes.all.first;
    final hasServingLabel =
        food.servingLabel != null && food.servingLabel!.trim().isNotEmpty;
    final gramsController = TextEditingController(
      text: food.servingGrams.toString(),
    );
    final portionsController = TextEditingController(text: '1');
    bool usePortionMode = hasServingLabel;
    bool submitting = false;
    String? sheetError;

    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final portionCount =
                double.tryParse(
                  portionsController.text.trim().replaceAll(',', '.'),
                ) ??
                0;
            final grams = usePortionMode
                ? (portionCount * food.servingGrams).round()
                : (int.tryParse(gramsController.text.trim()) ?? 0);

            final ratio = food.servingGrams > 0 ? grams / food.servingGrams : 0;
            final calcCalories = food.calories * ratio;
            final calcProtein = food.protein * ratio;
            final calcCarbs = food.carbs * ratio;
            final calcFat = food.fat * ratio;

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 8,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        _FoodThumbnail(url: food.imageUrl, size: 56),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                food.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${food.brand != null && food.brand!.isNotEmpty ? '${food.brand} • ' : ''}'
                                'Baz: ${food.servingLabel ?? '${food.servingGrams}g'} (${food.calories.toStringAsFixed(0)} kcal)',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: selectedMealType,
                      decoration: const InputDecoration(
                        labelText: 'Öğün',
                        prefixIcon: Icon(Icons.restaurant_outlined),
                      ),
                      items: MealTypes.all
                          .map(
                            (m) => DropdownMenuItem(value: m, child: Text(m)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setSheetState(() => selectedMealType = v);
                        }
                      },
                    ),
                    if (hasServingLabel) ...[
                      const SizedBox(height: 14),
                      SegmentedButton<bool>(
                        segments: [
                          ButtonSegment(
                            value: true,
                            label: Text('Porsiyon (${food.servingLabel})'),
                            icon: const Icon(Icons.restaurant),
                          ),
                          const ButtonSegment(
                            value: false,
                            label: Text('Gram (g)'),
                            icon: Icon(Icons.scale_outlined),
                          ),
                        ],
                        selected: {usePortionMode},
                        onSelectionChanged: (selection) {
                          setSheetState(() {
                            usePortionMode = selection.first;
                            if (usePortionMode) {
                              final currentGrams =
                                  int.tryParse(gramsController.text.trim()) ??
                                  food.servingGrams;
                              final calcPortion = food.servingGrams > 0
                                  ? currentGrams / food.servingGrams
                                  : 1.0;
                              portionsController.text = calcPortion
                                  .toStringAsFixed(
                                    calcPortion % 1 == 0 ? 0 : 1,
                                  );
                            } else {
                              gramsController.text = grams.toString();
                            }
                          });
                        },
                      ),
                    ],
                    const SizedBox(height: 14),
                    if (usePortionMode) ...[
                      TextField(
                        controller: portionsController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText:
                              'Miktar (${food.servingLabel}) — Toplam: ${grams}g',
                          prefixIcon: const Icon(Icons.exposure_plus_1),
                        ),
                        onChanged: (_) => setSheetState(() {}),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [0.5, 1.0, 1.5, 2.0, 3.0].map((preset) {
                          final label = preset % 1 == 0
                              ? preset.toInt().toString()
                              : preset.toString();
                          final isSelected =
                              (portionCount - preset).abs() < 0.01;
                          return ChoiceChip(
                            label: Text('$label × ${food.servingLabel}'),
                            selected: isSelected,
                            onSelected: (_) {
                              portionsController.text = label;
                              setSheetState(() {});
                            },
                          );
                        }).toList(),
                      ),
                    ] else ...[
                      TextField(
                        controller: gramsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Tüketilen Miktar (gram)',
                          prefixIcon: Icon(Icons.scale_outlined),
                          suffixText: 'g',
                        ),
                        onChanged: (_) => setSheetState(() {}),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [50, 100, 150, 200, 250].map((preset) {
                          final isSelected = grams == preset;
                          return ChoiceChip(
                            label: Text('${preset}g'),
                            selected: isSelected,
                            onSelected: (_) {
                              gramsController.text = preset.toString();
                              setSheetState(() {});
                            },
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _NutrientMini(
                            label: 'Kalori',
                            value: '${calcCalories.toStringAsFixed(0)} kcal',
                          ),
                          _NutrientMini(
                            label: 'Protein',
                            value: '${calcProtein.toStringAsFixed(1)} g',
                          ),
                          _NutrientMini(
                            label: 'Karb.',
                            value: '${calcCarbs.toStringAsFixed(1)} g',
                          ),
                          _NutrientMini(
                            label: 'Yağ',
                            value: '${calcFat.toStringAsFixed(1)} g',
                          ),
                        ],
                      ),
                    ),
                    if (sheetError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        sheetError!,
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: submitting || grams <= 0
                          ? null
                          : () async {
                              setSheetState(() {
                                submitting = true;
                                sheetError = null;
                              });
                              try {
                                await widget.authController.api.addMealLog(
                                  foodId: food.id,
                                  mealType: selectedMealType,
                                  consumedGrams: grams,
                                  logDate: widget.logDate,
                                );
                                NotificationService.instance.notifyMealAdded(
                                  foodName: food.name,
                                  mealType: selectedMealType,
                                  calories: calcCalories,
                                );
                                if (sheetContext.mounted) {
                                  FocusScope.of(sheetContext).unfocus();
                                  Navigator.pop(sheetContext, true);
                                }
                              } on ApiException catch (e) {
                                if (sheetContext.mounted) {
                                  setSheetState(() {
                                    sheetError = e.message;
                                    submitting = false;
                                  });
                                }
                              }
                            },
                      icon: submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.add_circle_outline),
                      label: Text('$selectedMealType Öğününe Ekle'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    Future.delayed(const Duration(milliseconds: 300), () {
      gramsController.dispose();
      portionsController.dispose();
    });

    if (added == true && mounted) {
      widget.onMealAdded?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${food.name} ($selectedMealType) eklendi.')),
      );
      if (!widget.embedded && Navigator.canPop(context)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && Navigator.canPop(context)) {
            Navigator.pop(context, true);
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Besin ara (örn: Tavuk, Yulaf, Süt)...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _loadFoods('');
                            },
                          )
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (value) => _loadFoods(value),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _loading ? null : () => _loadFoods(),
                child: const Text('Ara'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              FilterChip(
                label: const Text('OpenFoodFacts dahil'),
                selected: _includeExternal,
                onSelected: (selected) {
                  setState(() => _includeExternal = selected);
                  _loadFoods();
                },
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _loading ? null : _openBarcodeDialog,
                icon: const Icon(Icons.qr_code_scanner, size: 18),
                label: const Text('Barkod Ara'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cloud_off_outlined,
                          size: 48,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(height: 12),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton.tonal(
                          onPressed: _loadFoods,
                          child: const Text('Tekrar Dene'),
                        ),
                      ],
                    ),
                  ),
                )
              : _foods.isEmpty
              ? Center(
                  child: Text(
                    'Eşleşen besin bulunamadı.',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadFoods,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: _foods.length,
                    itemBuilder: (context, index) {
                      final food = _foods[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          leading: _FoodThumbnail(url: food.imageUrl, size: 52),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  food.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              if (food.isVerified)
                                const Padding(
                                  padding: EdgeInsets.only(left: 4),
                                  child: Icon(
                                    Icons.verified,
                                    size: 16,
                                    color: Colors.green,
                                  ),
                                ),
                            ],
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '${food.calories.toStringAsFixed(0)} kcal (${food.servingLabel ?? '${food.servingGrams}g'}) '
                              '• P:${food.protein}g K:${food.carbs}g Y:${food.fat}g',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          trailing: const Icon(
                            Icons.add_circle,
                            color: Colors.green,
                          ),
                          onTap: () => _openAddMealSheet(food),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );

    if (widget.embedded) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.initialMealType != null
              ? '${widget.initialMealType} - Besin Ekle'
              : 'Besin Ara ve Ekle',
        ),
      ),
      body: content,
    );
  }
}

class _FoodThumbnail extends StatelessWidget {
  final String? url;
  final double size;

  const _FoodThumbnail({required this.url, required this.size});

  @override
  Widget build(BuildContext context) {
    final hasUrl = url != null && url!.trim().isNotEmpty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: hasUrl
          ? Image.network(
              url!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _fallback(),
            )
          : _fallback(),
    );
  }

  Widget _fallback() {
    return Container(
      width: size,
      height: size,
      color: Colors.green.shade50,
      child: Icon(
        Icons.fastfood_outlined,
        color: Colors.green.shade700,
        size: size * 0.5,
      ),
    );
  }
}

class _NutrientMini extends StatelessWidget {
  final String label;
  final String value;

  const _NutrientMini({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
        ),
      ],
    );
  }
}
