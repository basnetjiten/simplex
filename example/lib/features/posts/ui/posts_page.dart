import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:simplex_flutter/simplex_extensions.dart';
import 'package:simplex_flutter/simplex_forms.dart';
import 'package:simplex_flutter/simplex_paging.dart';
import 'package:simplex_flutter/simplex_query.dart';
import 'package:simplex_flutter/simplex_ui.dart';

import '../data/post_model.dart';
import '../data/post_remote_source.dart';
import '../data/post_repository.dart';
import 'cubit/posts_cubit.dart';
import 'cubit/posts_state.dart';

class PostsPage extends StatelessWidget {
  const PostsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = PostRepository(
      PostRemoteSource(
        Dio(BaseOptions(baseUrl: 'https://jsonplaceholder.typicode.com')),
      ),
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider<PagingCubit<int, PostModel>>(
          create: (_) => PagingCubit<int, PostModel>(
            initialKey: 1,
            fetchFn: (page, search) async {
              final result = await repo.getPosts(page: page, search: search);
              return result.fold(
                (error) => throw Exception(error.mapErrorMessage((m) => m)),
                (posts) => (posts, posts.length == 10 ? page + 1 : null),
              );
            },
          )..fetchNext(),
        ),
        BlocProvider<QueryFilterBloc>(create: (_) => QueryFilterBloc()),
        BlocProvider<PostsCubit>(create: (_) => PostsCubit(repo)),
      ],
      child: const _PostsView(),
    );
  }
}

class _PostsView extends StatefulWidget {
  const _PostsView();

  @override
  State<_PostsView> createState() => _PostsViewState();
}

class _PostsViewState extends State<_PostsView> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<PagingCubit<int, PostModel>>().fetchNext();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<QueryFilterBloc, QueryFilterState>(
          listener: (ctx, state) {
            if (state.isSearch) {
              ctx.read<PagingCubit<int, PostModel>>().changeSearch(state.query);
            }
          },
        ),
        BlocListener<PostsCubit, PostsState>(
          listener: (ctx, state) {
            state.createStatus.maybeWhen(
              success: (message) {
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(
                    content: Text(message ?? 'Post created!'),
                    backgroundColor: Colors.green,
                  ),
                );
                ctx.read<PagingCubit<int, PostModel>>().refresh();
              },
              error: (error) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(
                    content: Text(error ?? 'Error creating post'),
                    backgroundColor: Colors.red,
                  ),
                );
              },
              orElse: () {},
            );
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              hintText: 'Search posts...',
              border: InputBorder.none,
              hintStyle: TextStyle(color: Colors.white60),
            ),
            style: const TextStyle(color: Colors.white),
            onChanged: (value) {
              context.read<QueryFilterBloc>().onSearchOrFilterChange(value);
            },
          ),
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _searchController.clear();
                context.read<QueryFilterBloc>().onSearchOrFilterChange('');
              },
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _showCreatePostSheet(context),
          child: const Icon(Icons.add),
        ),
        body:
            BlocBuilder<
              PagingCubit<int, PostModel>,
              PagingState<int, PostModel>
            >(
              builder: (context, state) {
                if (state.isLoading && state.items.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state.error != null && state.items.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          state.error?.toString() ?? 'Something went wrong',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => context
                              .read<PagingCubit<int, PostModel>>()
                              .refresh(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () =>
                      context.read<PagingCubit<int, PostModel>>().refresh(),
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(12),
                    itemCount: state.items.length + (state.hasNextPage ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= state.items.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }

                      final post = state.items[index];
                      return _PostCard(post: post);
                    },
                  ),
                );
              },
            ),
      ),
    );
  }

  void _showCreatePostSheet(BuildContext context) {
    final titleController = TextEditingController();
    final bodyController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return BlocProvider.value(
          value: context.read<PostsCubit>(),
          child: Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 24,
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Create New Post',
                  style: Theme.of(sheetContext).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                SimplexFormField(
                  controller: titleController,
                  labelText: 'Title',
                  hintText: 'Enter post title',
                ),
                const SizedBox(height: 12),
                SimplexFormField(
                  controller: bodyController,
                  labelText: 'Body',
                  hintText: 'Enter post body',
                  maxLines: 4,
                ),
                const SizedBox(height: 16),
                BlocBuilder<PostsCubit, PostsState>(
                  builder: (ctx, state) {
                    final isLoading = state.createStatus.maybeWhen(
                      loading: () => true,
                      orElse: () => false,
                    );
                    return ElevatedButton(
                      onPressed: isLoading
                          ? null
                          : () {
                              final title = titleController.text.trim();
                              final body = bodyController.text.trim();
                              if (title.isEmpty || body.isEmpty) {
                                ScaffoldMessenger.of(sheetContext).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Title and body are required',
                                    ),
                                  ),
                                );
                                return;
                              }
                              ctx.read<PostsCubit>().createPost(
                                title: title,
                                body: body,
                              );
                            },
                      child: isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Submit'),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PostCard extends StatelessWidget {
  final PostModel post;

  const _PostCard({required this.post});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Using SimplexCacheNetworkImage for avatar with placeholder
            SimplexCachedNetworkImage(
              imageUrl: 'https://i.pravatar.cc/150?u=${post.userId}',
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              imageBuilder: (context, imageProvider) => Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  image: DecorationImage(
                    image: imageProvider,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              placeholderWidget: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '${post.userId}',
                    style: TextStyle(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              errorWidget: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.person,
                  color: colorScheme.onErrorContainer,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    post.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    post.body,
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 13,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Chip(
                    label: Text('User ${post.userId}'),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: EdgeInsets.zero,
                    labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                    visualDensity: VisualDensity.compact,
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
