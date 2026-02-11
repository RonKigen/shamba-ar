import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../services/measurement_service.dart';
import '../core/models.dart';

class SavedPlotsScreen extends StatefulWidget {
  const SavedPlotsScreen({super.key});

  @override
  State<SavedPlotsScreen> createState() => _SavedPlotsScreenState();
}

enum PlotSortOption {
  nameAsc,
  nameDesc,
  dateNewest,
  dateOldest,
  areaLargest,
  areaSmallest,
}

class _SavedPlotsScreenState extends State<SavedPlotsScreen> {
  final MeasurementService _service = MeasurementService();
  bool _isLoading = true;
  String _searchQuery = '';
  PlotSortOption _sortOption = PlotSortOption.dateNewest;
  double? _minAreaFilter;
  double? _maxAreaFilter;

  @override
  void initState() {
    super.initState();
    _loadPlots();
  }

  Future<void> _loadPlots() async {
    await _service.initialize();
    setState(() {
      _isLoading = false;
    });
  }

  List<LandPlot> get _filteredAndSortedPlots {
    // Create a mutable copy of the list
    var plots = List<LandPlot>.from(_service.savedPlots);

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      plots = plots.where((plot) {
        return plot.name.toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();
    }

    // Apply area filters
    if (_minAreaFilter != null) {
      plots = plots
          .where((plot) => plot.boundary.areaInAcres >= _minAreaFilter!)
          .toList();
    }
    if (_maxAreaFilter != null) {
      plots = plots
          .where((plot) => plot.boundary.areaInAcres <= _maxAreaFilter!)
          .toList();
    }

    // Apply sorting
    switch (_sortOption) {
      case PlotSortOption.nameAsc:
        plots.sort((a, b) => a.name.compareTo(b.name));
      case PlotSortOption.nameDesc:
        plots.sort((a, b) => b.name.compareTo(a.name));
      case PlotSortOption.dateNewest:
        plots.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case PlotSortOption.dateOldest:
        plots.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      case PlotSortOption.areaLargest:
        plots.sort((a, b) => b.boundary.area.compareTo(a.boundary.area));
      case PlotSortOption.areaSmallest:
        plots.sort((a, b) => a.boundary.area.compareTo(b.boundary.area));
    }

    return plots;
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Search Plots'),
        content: TextField(
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Enter plot name...',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (value) {
            setState(() {
              _searchQuery = value;
            });
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _searchQuery = '';
              });
              Navigator.pop(context);
            },
            child: const Text('Clear'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  void _showFilterDialog() {
    showModalBottomSheet(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Filter & Sort',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),

              // Sort Options
              Text('Sort By', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Newest First'),
                    selected: _sortOption == PlotSortOption.dateNewest,
                    onSelected: (selected) {
                      if (selected) {
                        setModalState(
                          () => _sortOption = PlotSortOption.dateNewest,
                        );
                        setState(() => _sortOption = PlotSortOption.dateNewest);
                      }
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Oldest First'),
                    selected: _sortOption == PlotSortOption.dateOldest,
                    onSelected: (selected) {
                      if (selected) {
                        setModalState(
                          () => _sortOption = PlotSortOption.dateOldest,
                        );
                        setState(() => _sortOption = PlotSortOption.dateOldest);
                      }
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Largest Area'),
                    selected: _sortOption == PlotSortOption.areaLargest,
                    onSelected: (selected) {
                      if (selected) {
                        setModalState(
                          () => _sortOption = PlotSortOption.areaLargest,
                        );
                        setState(
                          () => _sortOption = PlotSortOption.areaLargest,
                        );
                      }
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Smallest Area'),
                    selected: _sortOption == PlotSortOption.areaSmallest,
                    onSelected: (selected) {
                      if (selected) {
                        setModalState(
                          () => _sortOption = PlotSortOption.areaSmallest,
                        );
                        setState(
                          () => _sortOption = PlotSortOption.areaSmallest,
                        );
                      }
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Name A-Z'),
                    selected: _sortOption == PlotSortOption.nameAsc,
                    onSelected: (selected) {
                      if (selected) {
                        setModalState(
                          () => _sortOption = PlotSortOption.nameAsc,
                        );
                        setState(() => _sortOption = PlotSortOption.nameAsc);
                      }
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Name Z-A'),
                    selected: _sortOption == PlotSortOption.nameDesc,
                    onSelected: (selected) {
                      if (selected) {
                        setModalState(
                          () => _sortOption = PlotSortOption.nameDesc,
                        );
                        setState(() => _sortOption = PlotSortOption.nameDesc);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Clear Filters Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    setModalState(() {
                      _minAreaFilter = null;
                      _maxAreaFilter = null;
                      _sortOption = PlotSortOption.dateNewest;
                    });
                    setState(() {
                      _minAreaFilter = null;
                      _maxAreaFilter = null;
                      _sortOption = PlotSortOption.dateNewest;
                    });
                  },
                  icon: const Icon(Icons.clear_all),
                  label: const Text('Clear All Filters'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final allPlots = _service.savedPlots;
    final plots = _filteredAndSortedPlots;
    final totalArea = _service.totalArea;

    return Scaffold(
      backgroundColor: AppTheme.softBeige,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Saved Plots'),
            if (_searchQuery.isNotEmpty ||
                _minAreaFilter != null ||
                _maxAreaFilter != null)
              Text(
                '${plots.length} of ${allPlots.length} plots',
                style: const TextStyle(fontSize: 12),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.search,
              color: _searchQuery.isNotEmpty ? AppTheme.accentGreen : null,
            ),
            onPressed: _showSearchDialog,
          ),
          IconButton(
            icon: Icon(
              Icons.filter_list,
              color:
                  (_minAreaFilter != null ||
                      _maxAreaFilter != null ||
                      _sortOption != PlotSortOption.dateNewest)
                  ? AppTheme.accentGreen
                  : null,
            ),
            onPressed: _showFilterDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Summary Card
          Container(
            margin: const EdgeInsets.all(16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Plots',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${plots.length}',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: AppTheme.primaryGreen,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 50,
                      color: AppTheme.highContrastText.withValues(alpha: 0.2),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Total Area',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${totalArea.toStringAsFixed(2)} acres',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: AppTheme.primaryGreen,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Plot List
          Expanded(
            child: plots.isEmpty
                ? _EmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: plots.length,
                    itemBuilder: (context, index) {
                      final plot = plots[index];
                      return Dismissible(
                        key: Key(plot.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          decoration: BoxDecoration(
                            color: AppTheme.errorRed,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        confirmDismiss: (direction) async {
                          return await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Delete Plot'),
                              content: Text('Delete "${plot.name}"?'),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppTheme.errorRed,
                                  ),
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          );
                        },
                        onDismissed: (direction) async {
                          await _service.deletePlot(plot.id);
                          setState(() {});
                        },
                        child: SavedPlotListItem(
                          plotName: plot.name,
                          area:
                              '${plot.boundary.area.toStringAsFixed(1)} m² (${plot.boundary.areaInAcres.toStringAsFixed(2)} acres)',
                          date: _formatDate(plot.createdAt),
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              '/measurement-results',
                              arguments: plot,
                            );
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.pushNamed(context, '/ar-camera');
        },
        icon: const Icon(Icons.add_location),
        label: const Text('New Plot'),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.landscape_outlined,
            size: 100,
            color: AppTheme.highContrastText.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 24),
          Text(
            'No Saved Plots',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: AppTheme.highContrastText.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Start measuring land to save plots',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.highContrastText.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () {
              // Navigate to AR measure screen
            },
            icon: const Icon(Icons.camera_alt),
            label: const Text('Measure Land'),
          ),
        ],
      ),
    );
  }
}
