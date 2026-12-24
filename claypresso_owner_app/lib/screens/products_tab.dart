import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/clay_widgets.dart';

class ProductsTab extends StatefulWidget {
  const ProductsTab({super.key});

  @override
  State<ProductsTab> createState() => _ProductsTabState();
}

class _ProductsTabState extends State<ProductsTab> {
  final _searchCtrl = TextEditingController();
  final _picker = ImagePicker();
  bool _loading = true;
  String? _error;
  List<dynamic> _products = [];
  List<dynamic> _categories = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final results = await Future.wait([
      ApiService.instance.getProducts(search: _searchCtrl.text),
      ApiService.instance.getCategories(),
    ]);
    if (!mounted) return;
    final prodRes = results[0];
    final catRes = results[1];

    if (prodRes.success) {
      final data = prodRes.data;
      final list = data is Map && data['products'] is List
          ? data['products'] as List<dynamic>
          : (data is List ? data : []);
      setState(() {
        _products = list;
        if (catRes.success && catRes.data is List) {
          _categories = catRes.data as List<dynamic>;
        }
        _loading = false;
      });
    } else {
      setState(() {
        _error = prodRes.error ?? 'Failed to load products.';
        _loading = false;
      });
    }
  }

  Future<void> _adjustStock(Map<String, dynamic> product, int delta) async {
    final current = (product['stock'] as num?)?.toInt() ?? 0;
    final next = current + delta;
    if (next < 0) return;
    final res = await ApiService.instance.adjustStock(product['id'].toString(), next);
    if (!mounted) return;
    if (res.success) {
      await _load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error ?? 'Could not update stock')),
      );
    }
  }

  Future<void> _openProductForm({Map<String, dynamic>? existing}) async {
    Map<String, dynamic>? fullProduct = existing;
    final List<String> imageUrls = [];

    // Fetch full product details on edit so ALL images & real description load
    if (existing != null) {
      final detailRes =
          await ApiService.instance.getProductDetail(existing['id'].toString());
      if (!mounted) return;
      if (detailRes.success && detailRes.data is Map<String, dynamic>) {
        fullProduct = detailRes.data as Map<String, dynamic>;
        final rawImages = fullProduct['images'];
        if (rawImages is List) {
          for (final img in rawImages) {
            if (img is Map && img['url'] != null) {
              imageUrls.add(img['url'].toString());
            } else if (img is String && img.isNotEmpty) {
              imageUrls.add(img);
            }
          }
        }
      } else if (existing['image'] != null && existing['image'].toString().isNotEmpty) {
        imageUrls.add(existing['image'].toString());
      }
    }

    final nameCtrl = TextEditingController(text: fullProduct?['name']?.toString() ?? '');
    final descCtrl = TextEditingController(
      text: fullProduct?['description']?.toString() ?? 'Handcrafted polymer clay piece.',
    );
    final priceCtrl = TextEditingController(text: fullProduct?['price']?.toString() ?? '');
    final stockCtrl = TextEditingController(text: fullProduct?['stock']?.toString() ?? '10');
    final rawProdType = fullProduct?['productionType']?.toString() ?? 'READY_MADE';
    String productionType =
        const ['READY_MADE', 'MADE_TO_ORDER', 'CUSTOM'].contains(rawProdType)
            ? rawProdType
            : 'READY_MADE';

    // Build deduplicated category options keyed by real DB id (fallback: slug/id)
    final categoryItems = <Map<String, String>>[];
    final seenCatKeys = <String>{};
    for (final raw in _categories) {
      if (raw is! Map) continue;
      final value = (raw['dbId'] ?? raw['id'] ?? raw['slug'] ?? '').toString();
      final name = (raw['name'] ?? '').toString();
      if (value.isEmpty || seenCatKeys.contains(value)) continue;
      seenCatKeys.add(value);
      categoryItems.add({
        'value': value,
        'name': name,
        'slug': (raw['slug'] ?? raw['id'] ?? '').toString(),
      });
    }

    // Resolve initial category selection strictly against available dropdown values
    String? categoryId;
    final productCatDbId = fullProduct?['categoryId']?.toString();
    final productCatName = fullProduct?['category'] is Map
        ? (fullProduct!['category'] as Map)['name']?.toString()
        : existing?['category']?.toString();
    final productCatSlug = fullProduct?['category'] is Map
        ? (fullProduct!['category'] as Map)['slug']?.toString()
        : null;

    if (categoryItems.isNotEmpty) {
      final matched = categoryItems.where((c) =>
          (productCatDbId != null && c['value'] == productCatDbId) ||
          (productCatSlug != null && c['slug'] == productCatSlug) ||
          (productCatName != null && c['name'] == productCatName));
      categoryId = matched.isNotEmpty ? matched.first['value'] : categoryItems.first['value'];
    }

    bool uploadingPhoto = false;
    bool saving = false;
    String? uploadError;

    Future<void> handleUploadFiles(
      List<XFile> files,
      BuildContext ctx,
      StateSetter setSheetState,
    ) async {
      if (files.isEmpty) return;
      setSheetState(() {
        uploadingPhoto = true;
        uploadError = null;
      });

      final failedMessages = <String>[];
      for (final file in files) {
        final uploadRes = await ApiService.instance.uploadProductImage(file.path);
        if (uploadRes.success && uploadRes.data != null && uploadRes.data!.isNotEmpty) {
          imageUrls.add(uploadRes.data!);
        } else {
          failedMessages.add(uploadRes.error ?? 'Failed to upload ${file.name}');
        }
      }

      if (!ctx.mounted) return;
      setSheetState(() {
        uploadingPhoto = false;
        if (failedMessages.isNotEmpty) {
          uploadError = failedMessages.first;
        }
      });
    }

    Future<void> pickFromCamera(BuildContext ctx, StateSetter setSheetState) async {
      try {
        final file = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 85,
          maxWidth: 1600,
          maxHeight: 1600,
        );
        if (file == null || !ctx.mounted) return;
        await handleUploadFiles([file], ctx, setSheetState);
      } catch (e) {
        if (!ctx.mounted) return;
        setSheetState(() => uploadError = 'Camera could not open. Check camera permission.');
      }
    }

    Future<void> pickFromGallery(BuildContext ctx, StateSetter setSheetState) async {
      try {
        final files = await _picker.pickMultiImage(
          imageQuality: 85,
          maxWidth: 1600,
          maxHeight: 1600,
        );
        if (files.isEmpty || !ctx.mounted) return;
        await handleUploadFiles(files, ctx, setSheetState);
      } catch (e) {
        if (!ctx.mounted) return;
        setSheetState(() => uploadError = 'Gallery could not open. Check photo permission.');
      }
    }

    if (!mounted) return;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ClayTheme.ivory,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 14,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: ClayTheme.lightTaupe,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  existing == null ? 'Add New Clay Piece' : 'Edit Product',
                  style: ClayTheme.display(22),
                ),
                const SizedBox(height: 14),

                // ── REAL PHOTO UPLOADER (Camera + Multi-Gallery) ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Product Photos',
                      style: ClayTheme.body(13, weight: FontWeight.w700),
                    ),
                    Text(
                      '${imageUrls.length} uploaded',
                      style: ClayTheme.body(11.5, color: ClayTheme.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Uploaded Photo Strip
                if (imageUrls.isNotEmpty) ...[
                  SizedBox(
                    height: 92,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: imageUrls.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, idx) {
                        final url = imageUrls[idx];
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            ProductThumb(
                              imagePath: url,
                              size: 86,
                              radius: 16,
                            ),
                            if (idx == 0)
                              Positioned(
                                bottom: 6,
                                left: 6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: ClayTheme.espresso.withValues(alpha: 0.85),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Cover',
                                    style: ClayTheme.body(9.5,
                                        weight: FontWeight.w700, color: ClayTheme.ivory),
                                  ),
                                ),
                              ),
                            Positioned(
                              top: -4,
                              right: -4,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: () => setSheetState(() => imageUrls.removeAt(idx)),
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: const BoxDecoration(
                                    color: ClayTheme.danger,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close_rounded,
                                      size: 14, color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                ] else ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
                    decoration: BoxDecoration(
                      color: ClayTheme.cream.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: ClayTheme.lightTaupe,
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.add_photo_alternate_outlined,
                            size: 32, color: ClayTheme.warmBrown),
                        const SizedBox(height: 4),
                        Text(
                          'Take a photo or pick from your phone gallery',
                          style: ClayTheme.body(12.5, color: ClayTheme.mutedBrown),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            uploadingPhoto ? null : () => pickFromCamera(ctx, setSheetState),
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text('Camera'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            uploadingPhoto ? null : () => pickFromGallery(ctx, setSheetState),
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: const Text('Gallery'),
                      ),
                    ),
                  ],
                ),

                if (uploadingPhoto) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: ClayTheme.warmBrown,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Uploading photo(s) to your shop...',
                        style: ClayTheme.body(12, color: ClayTheme.warmBrown),
                      ),
                    ],
                  ),
                ],

                if (uploadError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    uploadError!,
                    style: ClayTheme.body(12, color: ClayTheme.danger),
                  ),
                ],

                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Product Name *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Description *'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Price (₹) *'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: stockCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Stock *'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (categoryItems.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: categoryItems.any((c) => c['value'] == categoryId)
                        ? categoryId
                        : categoryItems.first['value'],
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: categoryItems
                        .map((c) => DropdownMenuItem<String>(
                              value: c['value'],
                              child: Text(c['name'] ?? ''),
                            ))
                        .toList(),
                    onChanged: (v) => setSheetState(() => categoryId = v),
                  ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: productionType,
                  decoration: const InputDecoration(labelText: 'Production Type'),
                  items: const [
                    DropdownMenuItem(value: 'READY_MADE', child: Text('Ready to Ship')),
                    DropdownMenuItem(value: 'MADE_TO_ORDER', child: Text('Made to Order')),
                    DropdownMenuItem(value: 'CUSTOM', child: Text('Custom')),
                  ],
                  onChanged: (v) {
                    if (v != null) setSheetState(() => productionType = v);
                  },
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (existing != null) ...[
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ClayTheme.danger,
                          side: const BorderSide(color: ClayTheme.danger),
                        ),
                        onPressed: saving || uploadingPhoto
                            ? null
                            : () async {
                                final del = await ApiService.instance
                                    .deleteProduct(existing['id'].toString());
                                if (!ctx.mounted) return;
                                if (del.success) {
                                  Navigator.pop(ctx, true);
                                } else {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(content: Text(del.error ?? 'Delete failed')),
                                  );
                                }
                              },
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Remove'),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: FilledButton(
                          onPressed: saving || uploadingPhoto
                              ? null
                              : () async {
                                  if (nameCtrl.text.trim().isEmpty) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      const SnackBar(
                                          content: Text('Please enter a product name.')),
                                    );
                                    return;
                                  }
                                  if (imageUrls.isEmpty) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'Please add at least one photo using Camera or Gallery.')),
                                    );
                                    return;
                                  }
                                  setSheetState(() => saving = true);
                                  final selectedCat = categoryItems
                                      .where((c) => c['value'] == categoryId);
                                  final payload = {
                                    'name': nameCtrl.text.trim(),
                                    'description': descCtrl.text.trim(),
                                    'price': double.tryParse(priceCtrl.text.trim()) ?? 0,
                                    'stock': int.tryParse(stockCtrl.text.trim()) ?? 0,
                                    'categoryId': categoryId,
                                    if (selectedCat.isNotEmpty)
                                      'categoryName': selectedCat.first['name'],
                                    'productionType': productionType,
                                    'images': imageUrls,
                                  };
                                  final res = existing == null
                                      ? await ApiService.instance.createProduct(payload)
                                      : await ApiService.instance
                                          .updateProduct(existing['id'].toString(), payload);
                                  if (!ctx.mounted) return;
                                  if (res.success) {
                                    Navigator.pop(ctx, true);
                                  } else {
                                    setSheetState(() => saving = false);
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      SnackBar(content: Text(res.error ?? 'Save failed')),
                                    );
                                  }
                                },
                          child: Text(
                            saving
                                ? 'Saving...'
                                : (existing == null ? 'Publish Product' : 'Save Changes'),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (saved == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ClayTheme.ivory,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: ClayTheme.espresso,
        foregroundColor: ClayTheme.ivory,
        shape: const StadiumBorder(),
        onPressed: () => _openProductForm(),
        icon: const Icon(Icons.add_rounded),
        label: Text(
          'Add Piece',
          style: ClayTheme.body(13.5, weight: FontWeight.w700, color: ClayTheme.ivory),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search charms, keychains, trays...',
                prefixIcon: const Icon(Icons.search_rounded, color: ClayTheme.warmBrown),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          _load();
                        },
                      )
                    : null,
              ),
              onSubmitted: (_) => _load(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: ClayTheme.warmBrown))
                : _error != null
                    ? Center(child: Text(_error!, style: ClayTheme.body(13.5)))
                    : _products.isEmpty
                        ? Center(
                            child: Text('No products found.',
                                style: ClayTheme.body(13.5, color: ClayTheme.textMuted)))
                        : RefreshIndicator(
                            color: ClayTheme.warmBrown,
                            onRefresh: _load,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(14, 6, 14, 96),
                              itemCount: _products.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 11),
                              itemBuilder: (_, idx) {
                                final p = _products[idx] as Map<String, dynamic>;
                                final stock = (p['stock'] as num?)?.toInt() ?? 0;
                                final low = stock <= 3;
                                return ClayCard(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      InkWell(
                                        borderRadius: BorderRadius.circular(14),
                                        onTap: () => _openProductForm(existing: p),
                                        child: ProductThumb(
                                          imagePath: p['image']?.toString(),
                                          size: 58,
                                          radius: 14,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: InkWell(
                                          onTap: () => _openProductForm(existing: p),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                p['name']?.toString() ?? '',
                                                style: ClayTheme.body(13.5,
                                                    weight: FontWeight.w700),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                p['category']?.toString() ?? '',
                                                style: ClayTheme.body(11.5,
                                                    color: ClayTheme.textMuted),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                '₹${p['price'] ?? 0}',
                                                style: ClayTheme.display(16,
                                                    color: ClayTheme.warmBrown,
                                                    weight: FontWeight.w700),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: ClayTheme.cream,
                                          borderRadius: BorderRadius.circular(999),
                                          border: Border.all(color: ClayTheme.border),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              onPressed: stock > 0
                                                  ? () => _adjustStock(p, -1)
                                                  : null,
                                              icon: const Icon(Icons.remove_rounded, size: 17),
                                              visualDensity: VisualDensity.compact,
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(
                                                  minWidth: 28, minHeight: 28),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 8, vertical: 3),
                                              decoration: BoxDecoration(
                                                color: low
                                                    ? ClayTheme.dangerBg
                                                    : ClayTheme.successBg,
                                                borderRadius: BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                '$stock',
                                                style: ClayTheme.body(
                                                  12.5,
                                                  weight: FontWeight.w800,
                                                  color: low
                                                      ? ClayTheme.danger
                                                      : ClayTheme.success,
                                                ),
                                              ),
                                            ),
                                            IconButton(
                                              onPressed: () => _adjustStock(p, 1),
                                              icon: const Icon(Icons.add_rounded, size: 17),
                                              visualDensity: VisualDensity.compact,
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(
                                                  minWidth: 28, minHeight: 28),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
