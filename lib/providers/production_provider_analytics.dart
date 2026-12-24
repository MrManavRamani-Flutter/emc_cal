part of 'production_provider.dart';

extension ProductionProviderAnalytics on ProductionProvider {
  void selectEntryRecord(ProductionRecord? record) {
    if (_entrySelectedRecord?.id == record?.id && record != null) {
      _entrySelectedRecord = null;
    } else {
      _entrySelectedRecord = record;
    }
    _notify();
  }

  void clearEntrySelection() {
    _entrySelectedRecord = null;
    _notify();
  }

  void selectRecord(ProductionRecord? record) {
    _dashboardSelectedRecord = record;
    _notify();
  }

  void toggleSelectId(int id) {
    if (_selectedIds.contains(id)) {
      _selectedIds.remove(id);
    } else {
      _selectedIds.add(id);
    }
    _notify();
  }

  void toggleSelectAll(bool selectAll) {
    _selectedIds.clear();
    if (selectAll) {
      for (final r in filteredRecords) {
        if (r.id != null) {
          _selectedIds.add(r.id!);
        }
      }
    }
    _notify();
  }

  void setSearchQuery(String query) {
    _searchQuery = query.trim().toLowerCase();
    _currentPage = 1;
    _syncSelectedRecord();
    _notify();
  }

  void setMachineFilter(String machineNo) {
    _selectedMachineFilter = machineNo;
    _currentPage = 1;
    _syncSelectedRecord();
    _notify();
  }

  void setDateRange(DateTime? from, DateTime? to) {
    if (from != null && to != null && from.isAfter(to)) {
      // Auto-correct range to prevent inverted date queries
      _fromDate = to;
      _toDate = from;
    } else {
      _fromDate = from;
      _toDate = to;
    }
    _currentPage = 1;
    _syncSelectedRecord();
    _notify();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedMachineFilter = 'All Machines';
    _selectedShiftFilter = 'All';
    _selectedAccountFilter = 'All Accounts';
    _fromDate = null;
    _toDate = null;
    _currentPage = 1;
    _syncSelectedRecord();
    _notify();
  }

  void _syncSelectedRecord() {
    final list = filteredRecords;
    if (_dashboardSelectedRecord != null && !list.any((r) => r.id == _dashboardSelectedRecord!.id)) {
      _dashboardSelectedRecord = null;
    }
    if (_entrySelectedRecord != null && !list.any((r) => r.id == _entrySelectedRecord!.id)) {
      _entrySelectedRecord = null;
    }
  }

  void setPage(int page) {
    _currentPage = page.clamp(1, max(1, totalPages));
    _notify();
  }

}
