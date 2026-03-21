import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../auth/auth_notifier.dart';
import '../auth/login_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/projects/presentation/projects_screen.dart';
import '../../features/projects/presentation/project_detail_screen.dart';
import '../../features/quotes/presentation/quotes_screen.dart';
import '../../features/quotes/presentation/quote_detail_screen.dart';
import '../../features/quotes/presentation/create_quote_screen.dart';
import '../../features/invoices/presentation/invoices_screen.dart';
import '../../features/invoices/presentation/invoice_detail_screen.dart';
import '../../features/expenses/presentation/expenses_screen.dart';
import '../../features/expenses/presentation/add_expense_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/tickets/presentation/tickets_screen.dart';
import '../../features/tickets/presentation/ticket_detail_screen.dart';
import '../../features/tickets/presentation/create_ticket_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final isLoggedIn = ref.watch(authNotifierProvider);

  return GoRouter(
    redirect: (context, state) {
      final isLoginRoute = state.matchedLocation == '/login';
      if (!isLoggedIn && !isLoginRoute) return '/login';
      if (isLoggedIn && isLoginRoute) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(path: '/', builder: (_, __) => const DashboardScreen()),
          GoRoute(path: '/projects', builder: (_, __) => const ProjectsScreen()),
          GoRoute(
            path: '/projects/:id',
            builder: (_, state) => ProjectDetailScreen(
              projectId: int.parse(state.pathParameters['id']!),
            ),
          ),
          GoRoute(path: '/quotes', builder: (_, __) => const QuotesScreen()),
          GoRoute(path: '/quotes/new', builder: (_, __) => const CreateQuoteScreen()),
          GoRoute(
            path: '/quotes/:id',
            builder: (_, state) => QuoteDetailScreen(
              quoteId: int.parse(state.pathParameters['id']!),
            ),
          ),
          GoRoute(path: '/invoices', builder: (_, __) => const InvoicesScreen()),
          GoRoute(
            path: '/invoices/:id',
            builder: (_, state) => InvoiceDetailScreen(
              invoiceId: int.parse(state.pathParameters['id']!),
            ),
          ),
          GoRoute(path: '/expenses', builder: (_, __) => const ExpensesScreen()),
          GoRoute(path: '/expenses/add', builder: (_, __) => const AddExpenseScreen()),
          GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
          GoRoute(path: '/tickets', builder: (_, __) => const TicketsScreen()),
          GoRoute(path: '/tickets/new', builder: (_, __) => const CreateTicketScreen()),
          GoRoute(
            path: '/tickets/:id',
            builder: (_, state) => TicketDetailScreen(
              ticketId: int.parse(state.pathParameters['id']!),
            ),
          ),
        ],
      ),
    ],
  );
});

class AppShell extends ConsumerStatefulWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _currentIndex = 0;

  final _tabs = const [
    (path: '/', icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard, label: 'Accueil'),
    (path: '/projects', icon: Icons.folder_outlined, activeIcon: Icons.folder, label: 'Projets'),
    (path: '/quotes', icon: Icons.description_outlined, activeIcon: Icons.description, label: 'Devis'),
    (path: '/invoices', icon: Icons.receipt_outlined, activeIcon: Icons.receipt, label: 'Factures'),
    (path: '/expenses', icon: Icons.payments_outlined, activeIcon: Icons.payments, label: 'Dépenses'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        body: widget.child,
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black.withAlpha(18), blurRadius: 16, offset: const Offset(0, -2))],
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 68,
              child: Row(
                children: List.generate(_tabs.length, (i) {
                  final tab = _tabs[i];
                  final selected = _currentIndex == i;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _currentIndex = i);
                        context.go(tab.path);
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: selected ? const Color(0xFFE6F4FF) : Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Icon(
                              selected ? tab.activeIcon : tab.icon,
                              color: selected ? const Color(0xFF1677FF) : const Color(0xFF8A9BB0),
                              size: 22,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            tab.label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
                              color: selected ? const Color(0xFF1677FF) : const Color(0xFF8A9BB0),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      );
}
