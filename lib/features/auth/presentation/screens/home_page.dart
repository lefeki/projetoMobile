import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../cart/data/cart_service.dart';
import '../../../catalog/data/clothing_item.dart';
import '../../../catalog/data/clothing_repository.dart';
import '../../../favorites/data/favorite_service.dart';
import '../../../orders/data/delivery_address.dart';
import '../../../orders/data/order_service.dart';
import '../../../orders/presentation/widgets/order_checkout_dialog.dart';
import '../../data/auth_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.authService});

  final AuthService authService;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final FavoriteService _favoriteService = FavoriteService();
  final CartService _cartService = CartService();
  final ClothingRepository _clothingRepository = ClothingRepository();
  final OrderService _orderService = OrderService();
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _selectedIds = <String>{};

  String _searchQuery = '';
  ClothingSortOption _sortOption = ClothingSortOption.name;
  int _selectedIndex = 0;
  bool _isSavingOrder = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _createOrder(List<ClothingItem> allItems) async {
    final user = widget.authService.currentUser;
    if (user == null) {
      _showMessage('Usuario nao autenticado.', isError: true);
      return;
    }

    final selectedItems = allItems
        .where((item) => _selectedIds.contains(item.id))
        .toList();

    if (selectedItems.isEmpty) {
      _showMessage(
        'Selecione pelo menos uma roupa para criar o pedido.',
        isError: true,
      );
      return;
    }

    final deliveryAddress = await showDialog<DeliveryAddress>(
      context: context,
      builder: (context) => OrderCheckoutDialog(
        itemCount: selectedItems.length,
        totalPrice: selectedItems.fold<double>(
          0,
          (runningTotal, item) => runningTotal + item.price,
        ),
      ),
    );

    if (!mounted || deliveryAddress == null) {
      return;
    }

    setState(() => _isSavingOrder = true);

    try {
      await _orderService.createOrder(
        userId: user.uid,
        selectedItems: selectedItems,
        deliveryAddress: deliveryAddress,
      );
      if (!mounted) return;
      setState(() {
        _selectedIds.clear();
        _selectedIndex = 4;
      });
      _showMessage('Pedido criado com sucesso.');
    } on FirebaseException catch (error) {
      _showMessage(
        error.code == 'permission-denied'
            ? 'Sem permissao para gravar pedidos no Firestore.'
            : error.code == 'out-of-stock'
            ? error.message ?? 'Uma das roupas ficou sem estoque.'
            : error.message ?? 'Nao foi possivel criar o pedido.',
        isError: true,
      );
    } catch (_) {
      _showMessage('Nao foi possivel criar o pedido.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSavingOrder = false);
      }
    }
  }

  void _toggleSelected(ClothingItem item, bool selected) {
    setState(() {
      if (selected) {
        _selectedIds.add(item.id);
      } else {
        _selectedIds.remove(item.id);
      }
    });
  }

  Future<void> _addFavorite(ClothingItem item) async {
    final user = widget.authService.currentUser;
    if (user == null) {
      _showMessage('Usuario nao autenticado.', isError: true);
      return;
    }

    try {
      await _favoriteService.addFavorite(userId: user.uid, item: item);
      _showMessage('Roupa salva em favoritos.');
    } on FirebaseException catch (error) {
      _showMessage(
        error.message ?? 'Nao foi possivel salvar nos favoritos.',
        isError: true,
      );
    }
  }

  Future<void> _addToCart(ClothingItem item) async {
    final user = widget.authService.currentUser;
    if (user == null) {
      _showMessage('Usuario nao autenticado.', isError: true);
      return;
    }

    try {
      await _cartService.addToCart(userId: user.uid, item: item);
      _showMessage('Roupa adicionada ao carrinho.');
    } on FirebaseException catch (error) {
      _showMessage(
        error.message ?? 'Nao foi possivel adicionar ao carrinho.',
        isError: true,
      );
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? Colors.red.shade700 : AppTheme.espresso,
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.authService.currentUser;
    final userName = user?.displayName?.trim();
    final userId = user?.uid;
    final screenWidth = MediaQuery.of(context).size.width;
    final horizontalPadding = screenWidth >= 1100 ? 32.0 : 20.0;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 76,
        titleSpacing: horizontalPadding,
        title: Row(
          children: [
            Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: AppTheme.paper,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.line),
              ),
              padding: const EdgeInsets.all(8),
              child: Image.asset('assets/logo.png'),
            ),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Araras Brecho',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Painel de operacao',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.warmGray,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (userName != null && userName.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.paper,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppTheme.line),
              ),
              child: Row(
                children: [
                  const Icon(Icons.person_outline, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    userName,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: EdgeInsets.only(right: horizontalPadding),
            child: TextButton.icon(
              onPressed: widget.authService.signOut,
              icon: const Icon(Icons.logout),
              label: const Text('Sair'),
            ),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF7F2EC),
              AppTheme.canvas,
            ],
          ),
        ),
        child: SafeArea(
          top: false,
          child: IndexedStack(
            index: _selectedIndex,
            children: [
              _HomeDashboardView(
                repository: _clothingRepository,
                orderService: _orderService,
                userId: userId,
                userName: userName,
                selectedCount: _selectedIds.length,
                onGoToSearch: () => setState(() => _selectedIndex = 1),
                onGoToOrders: () => setState(() => _selectedIndex = 4),
              ),
              _SearchAndCreateOrderView(
                searchController: _searchController,
                searchQuery: _searchQuery,
                sortOption: _sortOption,
                selectedIds: _selectedIds,
                isSavingOrder: _isSavingOrder,
                repository: _clothingRepository,
                onSearchChanged: (value) => setState(() => _searchQuery = value),
                onSortChanged: (value) => setState(() => _sortOption = value),
                onToggleSelected: _toggleSelected,
                onCreateOrder: _createOrder,
                onAddFavorite: _addFavorite,
                onAddToCart: _addToCart,
              ),
              _FavoritesView(
                userId: userId,
                favoriteService: _favoriteService,
              ),
              _CartView(
                userId: userId,
                cartService: _cartService,
              ),
              _OrdersView(
                userId: userId,
                orderService: _orderService,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        height: 74,
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            selectedIcon: Icon(Icons.manage_search),
            label: 'Pesquisar',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Favoritos',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            selectedIcon: Icon(Icons.shopping_bag),
            label: 'Carrinho',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Pedidos',
          ),
        ],
      ),
    );
  }
}

enum ClothingSortOption {
  name('Nome'),
  price('Preco'),
  type('Tipo');

  const ClothingSortOption(this.label);

  final String label;
}

class _HomeDashboardView extends StatelessWidget {
  const _HomeDashboardView({
    required this.repository,
    required this.orderService,
    required this.userId,
    required this.userName,
    required this.selectedCount,
    required this.onGoToSearch,
    required this.onGoToOrders,
  });

  final ClothingRepository repository;
  final OrderService orderService;
  final String? userId;
  final String? userName;
  final int selectedCount;
  final VoidCallback onGoToSearch;
  final VoidCallback onGoToOrders;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ClothingItem>>(
      stream: repository.watchClothes(),
      builder: (context, clothesSnapshot) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: userId == null ? null : orderService.watchOrders(userId!),
          builder: (context, ordersSnapshot) {
            final clothes = clothesSnapshot.data ?? const <ClothingItem>[];
            final orders = ordersSnapshot.data?.docs ?? const [];
            final topTypes = _countTypes(clothes);
            final cheapestItems = [...clothes]
              ..sort((a, b) => a.price.compareTo(b.price));
            final cheapest = cheapestItems.isEmpty ? null : cheapestItems.first;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _HeroBanner(
                        userName: userName,
                        selectedCount: selectedCount,
                        onGoToSearch: onGoToSearch,
                        onGoToOrders: onGoToOrders,
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: [
                          _MetricCard(
                            title: 'Roupas cadastradas',
                            value: '${clothes.length}',
                            subtitle: 'Itens com estoque disponivel no acervo',
                            icon: Icons.checkroom_outlined,
                          ),
                          _MetricCard(
                            title: 'Meus pedidos',
                            value: '${orders.length}',
                            subtitle: 'Pedidos ja criados por voce',
                            icon: Icons.receipt_long_outlined,
                          ),
                          _MetricCard(
                            title: 'Selecionadas agora',
                            value: '$selectedCount',
                            subtitle: 'Pecas prontas para pedido',
                            icon: Icons.shopping_bag_outlined,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        crossAxisAlignment: WrapCrossAlignment.start,
                        children: [
                          SizedBox(
                            width: 540,
                            child: _Panel(
                              title: 'Visao rapida do acervo',
                              subtitle: 'Resumo do que ja existe na colecao roupas.',
                              child: Column(
                                children: [
                                  _MiniInfoRow(
                                    label: 'Categorias mais comuns',
                                    value: topTypes.isEmpty
                                        ? 'Sem dados'
                                        : topTypes.take(3).join(', '),
                                  ),
                                  const SizedBox(height: 12),
                                  _MiniInfoRow(
                                    label: 'Peca mais barata',
                                    value: cheapest == null
                                        ? 'Sem dados'
                                        : '${cheapest.name} - R\$ ${cheapest.price.toStringAsFixed(2)}',
                                  ),
                                  const SizedBox(height: 12),
                                  _MiniInfoRow(
                                    label: 'Busca sugerida',
                                    value: 'Use termos como sapato, camisa, 37 ou bom',
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 540,
                            child: _Panel(
                              title: 'Proximo passo',
                              subtitle: 'Fluxo sugerido para usar o sistema.',
                              child: Column(
                                children: [
                                  _ActionLine(
                                    step: '1',
                                    text: 'Abra a aba Pesquisar e filtre as roupas.',
                                  ),
                                  const SizedBox(height: 12),
                                  _ActionLine(
                                    step: '2',
                                    text: 'Selecione as pecas desejadas.',
                                  ),
                                  const SizedBox(height: 12),
                                  _ActionLine(
                                    step: '3',
                                    text: 'Crie o pedido e acompanhe na aba Pedidos.',
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  List<String> _countTypes(List<ClothingItem> clothes) {
    final counts = <String, int>{};
    for (final item in clothes) {
      final key = item.type.trim().isEmpty ? 'Sem tipo' : item.type.trim();
      counts[key] = (counts[key] ?? 0) + 1;
    }

    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.map((entry) => '${entry.key} (${entry.value})').toList();
  }
}

class _SearchAndCreateOrderView extends StatelessWidget {
  const _SearchAndCreateOrderView({
    required this.searchController,
    required this.searchQuery,
    required this.sortOption,
    required this.selectedIds,
    required this.isSavingOrder,
    required this.repository,
    required this.onSearchChanged,
    required this.onSortChanged,
    required this.onToggleSelected,
    required this.onCreateOrder,
    required this.onAddFavorite,
    required this.onAddToCart,
  });

  final TextEditingController searchController;
  final String searchQuery;
  final ClothingSortOption sortOption;
  final Set<String> selectedIds;
  final bool isSavingOrder;
  final ClothingRepository repository;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<ClothingSortOption> onSortChanged;
  final void Function(ClothingItem item, bool selected) onToggleSelected;
  final Future<void> Function(List<ClothingItem> items) onCreateOrder;
  final Future<void> Function(ClothingItem item) onAddFavorite;
  final Future<void> Function(ClothingItem item) onAddToCart;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ClothingItem>>(
      stream: repository.watchClothes(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _CenteredMessage(
            title: 'Nao foi possivel carregar as roupas',
            subtitle: 'Verifique a colecao roupas e as regras do Firestore.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final items = snapshot.data ?? [];
        final visibleItems = _filterAndSortItems(items, searchQuery, sortOption);
        final totalSelected = items.where((item) => selectedIds.contains(item.id)).length;
        final selectedTotalPrice = items
            .where((item) => selectedIds.contains(item.id))
            .fold<double>(0, (runningTotal, item) => runningTotal + item.price);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionHeader(
                    title: 'Pesquisar roupas',
                    subtitle:
                        'Busque por nome, tipo, tamanho ou estado e selecione as pecas para montar um pedido.',
                  ),
                  const SizedBox(height: 20),
                  _Panel(
                    title: 'Filtros',
                    subtitle: 'Encontre rapidamente as pecas do acervo.',
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: 360,
                          child: TextField(
                            controller: searchController,
                            onChanged: onSearchChanged,
                            decoration: const InputDecoration(
                              labelText: 'Pesquisar roupa',
                              hintText: 'Ex.: camisa, sapato, 37, bom',
                              prefixIcon: Icon(Icons.search),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 220,
                          child: DropdownButtonFormField<ClothingSortOption>(
                            initialValue: sortOption,
                            decoration: const InputDecoration(
                              labelText: 'Ordenar por',
                            ),
                            items: ClothingSortOption.values
                                .map(
                                  (option) => DropdownMenuItem(
                                    value: option,
                                    child: Text(option.label),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                onSortChanged(value);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SelectionSummary(
                    totalSelected: totalSelected,
                    selectedTotalPrice: selectedTotalPrice,
                    isSavingOrder: isSavingOrder,
                    onCreateOrder: () => onCreateOrder(items),
                    actionLabel: 'Criar pedido',
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 560,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    padding: const EdgeInsets.all(18),
                    child: visibleItems.isEmpty
                        ? const _CenteredMessage(
                            title: 'Nenhuma roupa encontrada',
                            subtitle:
                                'Tente outro termo de busca ou cadastre mais itens na colecao roupas.',
                          )
                        : ListView.separated(
                            itemCount: visibleItems.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final item = visibleItems[index];
                              final isSelected = selectedIds.contains(item.id);

                              return _ClothingCard(
                                item: item,
                                isSelected: isSelected,
                                onChanged: (value) =>
                                    onToggleSelected(item, value ?? false),
                                onFavorite: () => onAddFavorite(item),
                                onAddToCart: () => onAddToCart(item),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<ClothingItem> _filterAndSortItems(
    List<ClothingItem> items,
    String query,
    ClothingSortOption sortOption,
  ) {
    final normalizedQuery = query.trim().toLowerCase();

    final filtered = items.where((item) {
      if (normalizedQuery.isEmpty) {
        return true;
      }

      final searchable = [
        item.name,
        item.type,
        item.size,
        item.condition,
      ].join(' ').toLowerCase();

      return searchable.contains(normalizedQuery);
    }).toList();

    switch (sortOption) {
      case ClothingSortOption.price:
        filtered.sort((a, b) => a.price.compareTo(b.price));
      case ClothingSortOption.type:
        filtered.sort((a, b) => a.type.toLowerCase().compareTo(b.type.toLowerCase()));
      case ClothingSortOption.name:
        filtered.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }

    return filtered;
  }
}

class _FavoritesView extends StatelessWidget {
  const _FavoritesView({
    required this.userId,
    required this.favoriteService,
  });

  final String? userId;
  final FavoriteService favoriteService;

  @override
  Widget build(BuildContext context) {
    if (userId == null) {
      return const _CenteredMessage(
        title: 'Usuario nao encontrado',
        subtitle: 'Entre novamente para visualizar seus favoritos.',
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: favoriteService.watchFavorites(userId!),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _CenteredMessage(
            title: 'Nao foi possivel carregar os favoritos',
            subtitle: 'Verifique as regras da colecao favorites.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = [...?snapshot.data?.docs]
          ..sort((a, b) {
            final left = a.data()['createdAt'];
            final right = b.data()['createdAt'];
            final leftMillis = left is Timestamp ? left.millisecondsSinceEpoch : 0;
            final rightMillis = right is Timestamp ? right.millisecondsSinceEpoch : 0;
            return rightMillis.compareTo(leftMillis);
          });

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionHeader(
                    title: 'Favoritos',
                    subtitle:
                        'Salve pecas interessantes e marque as prioritarias para atendimento.',
                  ),
                  const SizedBox(height: 20),
                  if (docs.isEmpty)
                    const SizedBox(
                      height: 320,
                      child: _CenteredMessage(
                        title: 'Nenhum favorito salvo',
                        subtitle:
                            'Use a aba Pesquisar para favoritar roupas do acervo.',
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: docs.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final data = docs[index].data();
                        final clothingId = (data['roupaId'] ?? '').toString();
                        final prioritario = data['prioritario'] == true;

                        return Container(
                          decoration: BoxDecoration(
                            color: AppTheme.paper,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.espresso.withValues(alpha: 0.04),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      (data['nome'] ?? 'Sem nome').toString(),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Remover',
                                    onPressed: () {
                                      favoriteService.removeFavorite(
                                        userId: userId!,
                                        clothingId: clothingId,
                                      );
                                    },
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  _InfoChip(label: (data['tipo'] ?? '').toString()),
                                  _InfoChip(
                                    label: 'Tam. ${(data['tamanho'] ?? '').toString()}',
                                  ),
                                  _InfoChip(
                                    label:
                                        'R\$ ${((data['preco'] ?? 0) as num).toDouble().toStringAsFixed(2)}',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              SwitchListTile(
                                value: prioritario,
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Marcar como prioridade'),
                                subtitle: const Text(
                                  'Atualiza o favorito sem remover o item da lista.',
                                ),
                                onChanged: (value) {
                                  favoriteService.updatePriority(
                                    userId: userId!,
                                    clothingId: clothingId,
                                    prioritario: value,
                                  );
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CartView extends StatelessWidget {
  const _CartView({
    required this.userId,
    required this.cartService,
  });

  final String? userId;
  final CartService cartService;

  @override
  Widget build(BuildContext context) {
    if (userId == null) {
      return const _CenteredMessage(
        title: 'Usuario nao encontrado',
        subtitle: 'Entre novamente para visualizar o carrinho.',
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: cartService.watchCartItems(userId!),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _CenteredMessage(
            title: 'Nao foi possivel carregar o carrinho',
            subtitle: 'Verifique as regras da colecao cart_items.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = [...?snapshot.data?.docs]
          ..sort((a, b) {
            final left = a.data()['updatedAt'];
            final right = b.data()['updatedAt'];
            final leftMillis = left is Timestamp ? left.millisecondsSinceEpoch : 0;
            final rightMillis = right is Timestamp ? right.millisecondsSinceEpoch : 0;
            return rightMillis.compareTo(leftMillis);
          });

        final total = docs.fold<double>(0, (runningTotal, doc) {
          final data = doc.data();
          final price = ((data['preco'] ?? 0) as num).toDouble();
          final quantity = ((data['quantidade'] ?? 0) as num).toInt();
          return runningTotal + (price * quantity);
        });

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionHeader(
                    title: 'Carrinho',
                    subtitle:
                        'Ajuste quantidades e acompanhe os itens que estao separados para pedido.',
                  ),
                  const SizedBox(height: 20),
                  _SelectionSummary(
                    totalSelected: docs.fold<int>(0, (runningTotal, doc) {
                      return runningTotal +
                          ((doc.data()['quantidade'] ?? 0) as num).toInt();
                    }),
                    selectedTotalPrice: total,
                    isSavingOrder: false,
                    onCreateOrder: null,
                    actionLabel: 'Resumo do carrinho',
                  ),
                  const SizedBox(height: 16),
                  if (docs.isEmpty)
                    const SizedBox(
                      height: 320,
                      child: _CenteredMessage(
                        title: 'Carrinho vazio',
                        subtitle:
                            'Adicione roupas pela aba Pesquisar para montar sua lista.',
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: docs.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final data = docs[index].data();
                        final clothingId = (data['roupaId'] ?? '').toString();
                        final quantity = ((data['quantidade'] ?? 0) as num).toInt();
                        final price = ((data['preco'] ?? 0) as num).toDouble();

                        return Container(
                          decoration: BoxDecoration(
                            color: AppTheme.paper,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.espresso.withValues(alpha: 0.04),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      (data['nome'] ?? 'Sem nome').toString(),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Remover',
                                    onPressed: () {
                                      cartService.removeFromCart(
                                        userId: userId!,
                                        clothingId: clothingId,
                                      );
                                    },
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  _InfoChip(label: (data['tipo'] ?? '').toString()),
                                  _InfoChip(
                                    label: 'Tam. ${(data['tamanho'] ?? '').toString()}',
                                  ),
                                  _InfoChip(
                                    label: 'Unit. R\$ ${price.toStringAsFixed(2)}',
                                  ),
                                  _InfoChip(
                                    label:
                                        'Subtotal R\$ ${(price * quantity).toStringAsFixed(2)}',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: quantity > 1
                                        ? () {
                                            cartService.updateQuantity(
                                              userId: userId!,
                                              clothingId: clothingId,
                                              quantity: quantity - 1,
                                            );
                                          }
                                        : null,
                                    icon: const Icon(Icons.remove),
                                    label: const Text('Diminuir'),
                                  ),
                                  const SizedBox(width: 10),
                                  _InfoChip(label: 'Qtd. $quantity'),
                                  const SizedBox(width: 10),
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      cartService.updateQuantity(
                                        userId: userId!,
                                        clothingId: clothingId,
                                        quantity: quantity + 1,
                                      );
                                    },
                                    icon: const Icon(Icons.add),
                                    label: const Text('Aumentar'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _OrdersView extends StatelessWidget {
  const _OrdersView({
    required this.userId,
    required this.orderService,
  });

  final String? userId;
  final OrderService orderService;

  @override
  Widget build(BuildContext context) {
    if (userId == null) {
      return const _CenteredMessage(
        title: 'Usuario nao encontrado',
        subtitle: 'Entre novamente para visualizar seus pedidos.',
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: orderService.watchOrders(userId!),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _CenteredMessage(
            title: 'Nao foi possivel carregar os pedidos',
            subtitle: 'Verifique as regras da colecao pedidos.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = [...?snapshot.data?.docs]
          ..sort((a, b) {
            final left = a.data()['createdAt'];
            final right = b.data()['createdAt'];
            final leftMillis = left is Timestamp ? left.millisecondsSinceEpoch : 0;
            final rightMillis = right is Timestamp ? right.millisecondsSinceEpoch : 0;
            return rightMillis.compareTo(leftMillis);
          });

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionHeader(
                    title: 'Meus pedidos',
                    subtitle: 'Acompanhe em tempo real tudo o que foi salvo no Firestore.',
                  ),
                  const SizedBox(height: 20),
                  if (docs.isEmpty)
                    const SizedBox(
                      height: 360,
                      child: _CenteredMessage(
                        title: 'Nenhum pedido criado ainda',
                        subtitle:
                            'Use a aba Pesquisar para selecionar roupas e criar seu primeiro pedido.',
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: docs.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final data = docs[index].data();
                        final totalItems = data['totalItems'] ?? 0;
                        final totalPrice = ((data['totalPrice'] ?? 0) as num).toDouble();
                        final status = (data['status'] ?? '').toString();
                        final createdAt = data['createdAt'];
                        final deliveryAddress =
                            (data['deliveryAddress'] as Map<String, dynamic>?) ??
                            const {};
                        final items = (data['items'] as List<dynamic>? ?? [])
                            .map((item) => (item['nome'] ?? '').toString())
                            .where((item) => item.isNotEmpty)
                            .join(', ');

                        final createdLabel = createdAt is Timestamp
                            ? '${createdAt.toDate().day.toString().padLeft(2, '0')}/${createdAt.toDate().month.toString().padLeft(2, '0')} ${createdAt.toDate().hour.toString().padLeft(2, '0')}:${createdAt.toDate().minute.toString().padLeft(2, '0')}'
                            : 'agora';

                        return Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.espresso.withValues(alpha: 0.04),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Pedido ${docs[index].id.substring(0, 6).toUpperCase()}',
                                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  _StatusPill(label: status),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  _InfoChip(label: '$totalItems item(ns)'),
                                  _InfoChip(
                                    label: 'R\$ ${totalPrice.toStringAsFixed(2)}',
                                  ),
                                  _InfoChip(label: createdLabel),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                items.isEmpty ? 'Sem itens listados.' : 'Roupas: $items',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: AppTheme.warmGray,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Entrega: ${_formatDeliveryAddress(deliveryAddress)}',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: AppTheme.warmGray,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

String _formatDeliveryAddress(Map<String, dynamic> address) {
  final street = (address['street'] ?? '').toString();
  final number = (address['number'] ?? '').toString();
  final neighborhood = (address['neighborhood'] ?? '').toString();
  final city = (address['city'] ?? '').toString();
  final state = (address['state'] ?? '').toString();
  final complement = (address['complement'] ?? '').toString();

  final base = '$street, $number - $neighborhood, $city/$state';
  if (complement.trim().isEmpty) {
    return base;
  }
  return '$base ($complement)';
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({
    required this.userName,
    required this.selectedCount,
    required this.onGoToSearch,
    required this.onGoToOrders,
  });

  final String? userName;
  final int selectedCount;
  final VoidCallback onGoToSearch;
  final VoidCallback onGoToOrders;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        image: const DecorationImage(
          image: AssetImage('assets/banner.png'),
          fit: BoxFit.cover,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.espresso.withValues(alpha: 0.12),
            blurRadius: 30,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.black.withValues(alpha: 0.18),
              Colors.black.withValues(alpha: 0.68),
            ],
          ),
        ),
        padding: const EdgeInsets.all(28),
        child: Wrap(
          spacing: 20,
          runSpacing: 20,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            SizedBox(
              width: 560,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Operacao de loja',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Bem-vinda${userName != null && userName!.isNotEmpty ? ', $userName' : ''}.',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Gerencie disponibilidade, pesquise pecas e registre pedidos de forma direta, sem excesso de etapas.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      ElevatedButton.icon(
                        onPressed: onGoToSearch,
                        icon: const Icon(Icons.search),
                        label: const Text('Pesquisar roupas'),
                      ),
                      OutlinedButton.icon(
                        onPressed: onGoToOrders,
                        icon: const Icon(Icons.receipt_long),
                        label: const Text('Ver pedidos'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.42),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 18,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              width: 230,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.18),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Selecao atual',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$selectedCount item(ns)',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Prontos para entrar no proximo pedido.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: AppTheme.warmGray,
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 352,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.paper,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.espresso.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 56,
            width: 56,
            decoration: BoxDecoration(
              color: AppTheme.accentSoft,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, color: AppTheme.accent),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.warmGray,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.warmGray,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppTheme.paper,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.espresso.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.warmGray,
            ),
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}

class _MiniInfoRow extends StatelessWidget {
  const _MiniInfoRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.warmGray,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 3,
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ActionLine extends StatelessWidget {
  const _ActionLine({
    required this.step,
    required this.text,
  });

  final String step;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 30,
          width: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppTheme.accent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            step,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class _SelectionSummary extends StatelessWidget {
  const _SelectionSummary({
    required this.totalSelected,
    required this.selectedTotalPrice,
    required this.isSavingOrder,
    required this.onCreateOrder,
    required this.actionLabel,
  });

  final int totalSelected;
  final double selectedTotalPrice;
  final bool isSavingOrder;
  final VoidCallback? onCreateOrder;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.paper,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.espresso.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        runSpacing: 12,
        spacing: 16,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$totalSelected roupa(s) selecionada(s)',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Total estimado: R\$ ${selectedTotalPrice.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppTheme.warmGray,
                ),
              ),
            ],
          ),
          if (onCreateOrder != null)
            ElevatedButton.icon(
              onPressed: isSavingOrder ? null : onCreateOrder,
              icon: const Icon(Icons.shopping_bag_outlined),
              label: Text(isSavingOrder ? 'Salvando...' : actionLabel),
            )
          else
            Text(
              actionLabel,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.warmGray,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }
}

class _ClothingCard extends StatelessWidget {
  const _ClothingCard({
    required this.item,
    required this.isSelected,
    required this.onChanged,
    required this.onFavorite,
    required this.onAddToCart,
  });

  final ClothingItem item;
  final bool isSelected;
  final ValueChanged<bool?> onChanged;
  final VoidCallback onFavorite;
  final VoidCallback onAddToCart;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: AppTheme.paper,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isSelected
              ? AppTheme.accent
              : AppTheme.espresso.withValues(alpha: 0.06),
          width: isSelected ? 1.6 : 1,
        ),
      ),
      child: CheckboxListTile(
        value: isSelected,
        onChanged: onChanged,
        controlAffinity: ListTileControlAffinity.leading,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.name,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _InfoChip(label: item.type),
                _InfoChip(label: 'Tam. ${item.size}'),
                _InfoChip(label: item.condition),
                _InfoChip(label: 'R\$ ${item.price.toStringAsFixed(2)}'),
                _InfoChip(label: 'Qtd. ${item.quantity}'),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: onFavorite,
                  icon: const Icon(Icons.favorite_border),
                  label: const Text('Favoritar'),
                ),
                OutlinedButton.icon(
                  onPressed: onAddToCart,
                  icon: const Icon(Icons.shopping_bag_outlined),
                  label: const Text('Carrinho'),
                ),
              ],
            ),
          ],
        ),
        subtitle: null,
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.paper,
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.accentSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppTheme.accent,
        ),
      ),
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppTheme.warmGray,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
