import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shimmer/shimmer.dart';
import 'package:simplex_flutter/simplex_extensions.dart';
import 'package:simplex_flutter/simplex_paging.dart';
import 'package:simplex_flutter/simplex_ui.dart';

import '../data/country_model.dart';
import '../data/country_remote_source.dart';
import '../data/country_repository.dart';

class CountriesPage extends StatelessWidget {
  const CountriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = CountryRepository(CountryRemoteSource());
    return BlocProvider(
      create: (_) => PagingCubit<int, CountryModel>(
        initialKey: 1,
        fetchFn: (page, search) async {
          final result = await repo.getCountries(search: search);
          return result.fold(
            (error) => throw error.mapErrorMessage((message) => message),
            (items) => (items, null), // all in one page, no next key
          );
        },
      )..fetchNext(),
      child: const _CountriesBody(),
    );
  }
}

class _CountriesBody extends StatefulWidget {
  const _CountriesBody();

  @override
  State<_CountriesBody> createState() => _CountriesBodyState();
}

class _CountriesBodyState extends State<_CountriesBody> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final cubit = context.read<PagingCubit<int, CountryModel>>();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Countries'),
            const SizedBox(width: 10),
            Chip(
              label: const Text(
                'GraphQL',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              backgroundColor: Colors.deepPurple,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name or continent…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchController,
                  builder: (_, value, _) => value.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            cubit.changeSearch(null);
                          },
                        ),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 0,
                  horizontal: 16,
                ),
              ),
              onChanged: (val) =>
                  cubit.changeSearch(val.trim().isEmpty ? null : val.trim()),
            ),
          ),

          // List
          Expanded(
            child:
                BlocBuilder<
                  PagingCubit<int, CountryModel>,
                  PagingState<int, CountryModel>
                >(
                  builder: (context, state) {
                    if (state.isLoading && state.items.isEmpty) {
                      return _ShimmerGrid();
                    }

                    if (state.error != null && state.items.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 56,
                              color: colorScheme.error,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Failed to load countries',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            FilledButton.icon(
                              onPressed: cubit.refresh,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Retry'),
                            ),
                          ],
                        ),
                      );
                    }

                    if (state.items.isEmpty) {
                      return const Center(child: Text('No countries found.'));
                    }

                    return RefreshIndicator(
                      onRefresh: cubit.refresh,
                      child: GridView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 80),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              childAspectRatio: 0.9,
                            ),
                        itemCount: state.items.length,
                        itemBuilder: (context, index) {
                          final country = state.items[index];
                          return _CountryCard(country: country);
                        },
                      ),
                    );
                  },
                ),
          ),

          // Info bar
          Container(
            width: double.infinity,
            color: Colors.deepPurple.withValues(alpha: 0.08),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.cloud_outlined,
                  size: 14,
                  color: Colors.deepPurple.shade400,
                ),
                const SizedBox(width: 6),
                Text(
                  'Data from GraphQL API · countries.trevorblades.com',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.deepPurple.shade400,
                    fontWeight: FontWeight.w500,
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

class _CountryCard extends StatelessWidget {
  final CountryModel country;
  const _CountryCard({required this.country});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Flag image using SimplexCachedNetworkImage
            SimplexCachedNetworkImage(
              imageUrl:
                  'https://flagcdn.com/w160/${country.code.toLowerCase()}.png',
              width: 64,
              height: 40,
              fit: BoxFit.cover,
              placeholderWidget: Container(
                width: 64,
                height: 40,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Center(
                  child: Text(
                    country.emoji ?? '🏳',
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              errorWidget: Container(
                width: 64,
                height: 40,
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Center(
                  child: Text(
                    country.emoji ?? '🏳',
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Country name
            Text(
              country.name,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),

            // Capital
            if (country.capital != null && country.capital!.isNotEmpty)
              Text(
                country.capital!,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),

            const SizedBox(height: 8),

            // Continent chip
            Chip(
              label: Text(
                country.continent,
                style: TextStyle(
                  fontSize: 10,
                  color: colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
              backgroundColor: colorScheme.primaryContainer,
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}

class _ShimmerGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final baseColor = Colors.grey.shade300;
    final highlightColor = Colors.grey.shade100;

    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      child: GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.9,
        ),
        itemCount: 10,
        itemBuilder: (_, _) => Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
