import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/cards/cards_bloc.dart';
import '../models/credit_card.dart';
import '../theme/app_theme.dart';
import '../widgets/credit_card_widget.dart';
import '../widgets/glass_container.dart';
import '../widgets/card_details_bottom_sheet.dart';
import '../injection.dart';
import '../services/auth_service.dart';
import 'settings_screen.dart';
import 'help_screen.dart';
import 'add_edit_card_screen.dart';
import 'auth/auth_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _currentIndex = 0;
  late AnimationController _fabController;
  late Animation<double> _fabAnimation;
  final AuthService _authService = sl<AuthService>();
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fabAnimation = CurvedAnimation(
      parent: _fabController,
      curve: Curves.easeInOut,
    );
    _fabController.forward();

    // Set up session expired callback
    _authService.setSessionExpiredCallback(() {
      if (mounted) {
        _navigateToAuth();
      }
    });

    // Check authentication before loading cards
    _checkAuthenticationAndLoadCards();
  }

  void _checkAuthenticationAndLoadCards() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_authService.isAuthenticated) {
        _navigateToAuth();
        return;
      }
      context.read<CardsBloc>().add(LoadCards());
    });
  }

  void _navigateToAuth() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
    );
  }

  @override
  void dispose() {
    _fabController.dispose();
    _searchController.dispose();
    _authService.setSessionExpiredCallback(null); // Clear callback to prevent memory leaks
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppTheme.primaryBlue,
              AppTheme.darkBlue,
            ],
          ),
        ),
        child: _buildBody(),
      ),
      floatingActionButton: _currentIndex == 0 ? _buildFloatingActionButton() : null,
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    String title = 'My Cards';
    switch (_currentIndex) {
      case 1:
        title = 'Settings';
        break;
      case 2:
        title = 'Help';
        break;
    }

    return AppBar(
      title: _isSearching && _currentIndex == 0 ? _buildSearchField() : Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      backgroundColor: Colors.transparent,
      elevation: 0,
      actions: _currentIndex == 0
          ? [
              IconButton(
                onPressed: _toggleSearch,
                icon: Icon(
                  _isSearching ? Icons.close : Icons.search,
                  color: Colors.white,
                ),
              ),
              if (!_isSearching)
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: Colors.white),
                  onSelected: (value) {
                    if (value == 'logout') {
                      _logout();
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'logout',
                      child: Row(
                        children: [
                          Icon(Icons.logout, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Logout'),
                        ],
                      ),
                    ),
                  ],
                ),
            ]
          : null,
    );
  }

  Widget _buildBody() {
    switch (_currentIndex) {
      case 0:
        return _buildCardsView();
      case 1:
        return const SettingsScreen();
      case 2:
        return const HelpScreen();
      default:
        return _buildCardsView();
    }
  }

  Widget _buildCardsView() {
    return SafeArea(
      child: BlocBuilder<CardsBloc, CardsState>(
        builder: (context, state) {
          if (state is CardsLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is CardsError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Error: ${state.message}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.read<CardsBloc>().add(LoadCards()),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          // Handle different states
          List<CreditCard> cards = [];
          List<CreditCard> displayCards = [];
          bool showLoadingIndicator = false;
          String? operationMessage;

          if (state is CardsLoaded) {
            cards = state.cards;
            displayCards = state.displayCards; // This handles search filtering
          } else if (state is CardOperationInProgress) {
            cards = state.cards;
            displayCards = state.cards;
            showLoadingIndicator = true;
            operationMessage = state.operation;
          } else if (state is CardOperationSuccess) {
            cards = state.cards;
            displayCards = state.cards;
            operationMessage = state.message;
          }

          if (cards.isEmpty) {
            return _buildEmptyState();
          }

          if (displayCards.isEmpty && _isSearching) {
            return _buildNoSearchResultsState();
          }

          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Operation status indicator
                if (showLoadingIndicator || operationMessage != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: showLoadingIndicator
                          ? AppTheme.accentTeal.withValues(alpha: 0.2)
                          : AppTheme.success.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: showLoadingIndicator
                            ? AppTheme.accentTeal.withValues(alpha: 0.5)
                            : AppTheme.success.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        if (showLoadingIndicator) ...[
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentTeal),
                            ),
                          ),
                        ] else ...[
                          Icon(
                            Icons.check_circle,
                            color: AppTheme.success,
                            size: 16,
                          ),
                        ],
                        const SizedBox(width: 8),
                        Text(
                          operationMessage ?? '',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Featured card section (only show when not searching)
                if (cards.isNotEmpty && !_isSearching) ...[
                  GlassContainer(
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.only(bottom: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.star,
                              color: Colors.amber,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Primary Card',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        CreditCardWidget(
                          card: cards.firstWhere((card) => card.isDefault, orElse: () => cards.first),
                          isCompact: true,
                          onTap: () {
                            final defaultCard = cards.firstWhere((card) => card.isDefault, orElse: () => cards.first);
                            _showCardDetails(defaultCard);
                          },
                        ),
                      ],
                    ),
                  ),
                ],

                // All cards section
                Text(
                  _isSearching
                      ? 'Search Results (${displayCards.length})'
                      : 'All Cards (${cards.length})',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 16),

                // Cards list with drag and drop (disable drag when searching)
                Expanded(
                  child: _isSearching
                      ? ListView.builder(
                          itemCount: displayCards.length,
                          itemBuilder: (context, index) {
                            final card = displayCards[index];
                            return CardListTile(
                              key: ValueKey(card.id),
                              card: card,
                              isDraggable: false,
                              onTap: () => _showCardDetails(card),
                              onEdit: () => _editCard(card),
                              onDelete: () => _deleteCard(card),
                            );
                          },
                        )
                      : ReorderableListView.builder(
                          onReorder: (oldIndex, newIndex) => _reorderCards(displayCards, oldIndex, newIndex),
                          itemCount: displayCards.length,
                          itemBuilder: (context, index) {
                            final card = displayCards[index];
                            return CardListTile(
                              key: ValueKey(card.id),
                              card: card,
                              isDraggable: true,
                              onTap: () => _showCardDetails(card),
                              onEdit: () => _editCard(card),
                              onDelete: () => _deleteCard(card),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: GlassContainer(
        padding: const EdgeInsets.all(32),
        margin: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.account_balance_wallet_outlined,
              size: 80,
              color: Colors.white.withValues(alpha:0.7),
            ),
            const SizedBox(height: 24),
            Text(
              'No Cards Added',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),
            Text(
              'Tap the + button to add your first credit card',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha:0.8),
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _addCard,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha:0.2),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Add Card'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoSearchResultsState() {
    return Center(
      child: GlassContainer(
        padding: const EdgeInsets.all(32),
        margin: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off,
              size: 64,
              color: Colors.white.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 16),
            Text(
              'No Results Found',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try searching with different keywords',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingActionButton() {
    return ScaleTransition(
      scale: _fabAnimation,
      child: FloatingActionButton(
        onPressed: _addCard,
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.primaryBlue,
        elevation: 8,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark.withValues(alpha:0.9),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha:0.3),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            backgroundColor: Colors.transparent,
            selectedItemColor: AppTheme.accentBlue,
            unselectedItemColor: AppTheme.darkGray,
            type: BottomNavigationBarType.fixed,
            elevation: 0,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.account_balance_wallet),
                label: 'My Cards',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.settings),
                label: 'Settings',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.help),
                label: 'Help',
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCardDetails(CreditCard card) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      enableDrag: true,
      builder: (context) => CardDetailsBottomSheet(card: card),
    );
  }

  void _addCard() {
    // Check authentication before allowing navigation
    if (!_authService.isAuthenticated) {
      _navigateToAuth();
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const AddEditCardScreen(),
      ),
    );
  }

  void _editCard(CreditCard card) {
    // Check authentication before allowing navigation
    if (!_authService.isAuthenticated) {
      _navigateToAuth();
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AddEditCardScreen(card: card),
      ),
    );
  }

  void _deleteCard(CreditCard card) {
    // Check authentication before allowing deletion
    if (!_authService.isAuthenticated) {
      _navigateToAuth();
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Delete Card',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to delete this card?',
          style: TextStyle(color: Colors.white.withValues(alpha:0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              context.read<CardsBloc>().add(DeleteCard(card.id));
              Navigator.of(context).pop();
            },
            style: TextButton.styleFrom(foregroundColor: AppTheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Logout',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to logout?',
          style: TextStyle(color: Colors.white.withValues(alpha:0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              _authService.logout();
              Navigator.of(context).pop();
              _navigateToAuth();
            },
            style: TextButton.styleFrom(foregroundColor: AppTheme.error),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  void _reorderCards(List<CreditCard> cards, int oldIndex, int newIndex) {
    // Adjust newIndex if necessary
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }

    // Create a copy of the list to reorder
    final reorderedCards = List<CreditCard>.from(cards);
    final card = reorderedCards.removeAt(oldIndex);
    reorderedCards.insert(newIndex, card);

    // Reassign priorities based on new order
    // Higher index = higher priority (cards at top have higher priority)
    final updatedCards = <CreditCard>[];
    for (int i = 0; i < reorderedCards.length; i++) {
      final newPriority = reorderedCards.length - i - 1; // Reverse order for priority
      final updatedCard = reorderedCards[i].copyWith(priority: newPriority);
      updatedCards.add(updatedCard);
    }

    // Use batch update for better performance
    context.read<CardsBloc>().add(BatchUpdateCards(updatedCards));
  }

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchController.clear();
        context.read<CardsBloc>().add(SearchCards(''));
      }
    });
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      autofocus: true,
      style: const TextStyle(color: Colors.white),
      decoration: const InputDecoration(
        hintText: 'Search cards...',
        hintStyle: TextStyle(color: Colors.white70),
        border: InputBorder.none,
      ),
      onChanged: (query) {
        context.read<CardsBloc>().add(SearchCards(query));
      },
    );
  }
}