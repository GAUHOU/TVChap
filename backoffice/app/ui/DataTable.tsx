"use client";

import type { ReactNode } from "react";
import { useEffect, useMemo, useState } from "react";
import {
  ArrowDownIcon,
  ArrowUpDownIcon,
  ArrowUpIcon,
  ChevronLeftIcon,
  ChevronRightIcon,
  DownloadIcon,
  SearchIcon,
  XIcon,
} from "./Icons";

export type DataColumn<T> = {
  key: string;
  header: string;
  align?: "left" | "right";
  sortValue?: (row: T) => string | number | boolean | null | undefined;
  exportValue?: (row: T) => string | number | boolean | null | undefined;
  render: (row: T) => ReactNode;
};

export type BulkAction<T> = {
  label: string;
  tone?: "activate" | "deactivate" | "danger";
  onRun: (selectedRows: T[]) => Promise<void> | void;
};

type DataTableProps<T> = {
  title: string;
  rows: T[];
  totalCount?: number;
  getRowId: (row: T) => string;
  columns: DataColumn<T>[];
  loading?: boolean;
  loadingLabel?: string;
  emptyLabel: string;
  searchQuery: string;
  onSearchChange: (value: string) => void;
  searchPlaceholder?: string;
  searchAriaLabel?: string;
  filters?: ReactNode;
  bulkActions?: BulkAction<T>[];
  exportFilename?: string;
};

export function DataTable<T>({
  title,
  rows,
  totalCount,
  getRowId,
  columns,
  loading = false,
  loadingLabel = "Chargement…",
  emptyLabel,
  searchQuery,
  onSearchChange,
  searchPlaceholder = "Rechercher…",
  searchAriaLabel = "Rechercher",
  filters,
  bulkActions,
  exportFilename = "export-tvchap.csv",
}: DataTableProps<T>) {
  const [sortKey, setSortKey] = useState<string | null>(null);
  const [sortDir, setSortDir] = useState<"asc" | "desc">("asc");
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState(10);
  const [density, setDensity] = useState<"comfort" | "compact">("comfort");
  const [selectedIds, setSelectedIds] = useState<Set<string>>(new Set());
  const [runningBulk, setRunningBulk] = useState(false);

  const sortedRows = useMemo(() => {
    if (!sortKey) return rows;
    const column = columns.find((col) => col.key === sortKey);
    if (!column?.sortValue) return rows;
    const getValue = column.sortValue;
    return [...rows].sort((a, b) => {
      const va = getValue(a);
      const vb = getValue(b);
      if (va == null && vb == null) return 0;
      if (va == null) return 1;
      if (vb == null) return -1;
      let cmp = 0;
      if (typeof va === "number" && typeof vb === "number") {
        cmp = va - vb;
      } else if (typeof va === "boolean" && typeof vb === "boolean") {
        cmp = Number(va) - Number(vb);
      } else {
        cmp = String(va).localeCompare(String(vb), "fr", { sensitivity: "base" });
      }
      return sortDir === "asc" ? cmp : -cmp;
    });
  }, [columns, rows, sortDir, sortKey]);

  const totalPages = Math.max(1, Math.ceil(sortedRows.length / pageSize));
  const safePage = Math.min(page, totalPages);

  useEffect(() => {
    setPage(1);
  }, [searchQuery, rows.length, pageSize]);

  useEffect(() => {
    const validIds = new Set(rows.map(getRowId));
    setSelectedIds((prev) => {
      const next = new Set([...prev].filter((id) => validIds.has(id)));
      return next.size === prev.size ? prev : next;
    });
  }, [getRowId, rows]);

  const pagedRows = useMemo(() => {
    const start = (safePage - 1) * pageSize;
    return sortedRows.slice(start, start + pageSize);
  }, [pageSize, safePage, sortedRows]);

  const hasBulk = Boolean(bulkActions && bulkActions.length > 0);
  const pageIds = useMemo(() => pagedRows.map(getRowId), [getRowId, pagedRows]);
  const allPageSelected = pageIds.length > 0 && pageIds.every((id) => selectedIds.has(id));
  const somePageSelected = pageIds.some((id) => selectedIds.has(id)) && !allPageSelected;

  function toggleSort(key: string) {
    if (sortKey === key) {
      if (sortDir === "asc") {
        setSortDir("desc");
      } else {
        setSortKey(null);
        setSortDir("asc");
      }
    } else {
      setSortKey(key);
      setSortDir("asc");
    }
  }

  function toggleAllOnPage() {
    setSelectedIds((prev) => {
      const next = new Set(prev);
      if (allPageSelected) {
        pageIds.forEach((id) => next.delete(id));
      } else {
        pageIds.forEach((id) => next.add(id));
      }
      return next;
    });
  }

  function toggleRow(id: string) {
    setSelectedIds((prev) => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id);
      else next.add(id);
      return next;
    });
  }

  function exportCsv() {
    const exportCols = columns.filter((col) => col.exportValue || col.sortValue);
    if (exportCols.length === 0) return;
    const escape = (val: unknown) => {
      const str = val == null ? "" : String(val);
      return `"${str.replace(/"/g, '""')}"`;
    };
    const headerLine = exportCols.map((col) => escape(col.header)).join(";");
    const bodyLines = sortedRows.map((row) =>
      exportCols
        .map((col) => escape((col.exportValue ?? col.sortValue)?.(row)))
        .join(";"),
    );
    const csv = `\uFEFF${[headerLine, ...bodyLines].join("\r\n")}`;
    const blob = new Blob([csv], { type: "text/csv;charset=utf-8;" });
    const url = URL.createObjectURL(blob);
    const link = document.createElement("a");
    link.href = url;
    link.download = exportFilename;
    link.click();
    URL.revokeObjectURL(url);
  }

  async function runBulkAction(action: BulkAction<T>) {
    const selectedRows = rows.filter((row) => selectedIds.has(getRowId(row)));
    if (selectedRows.length === 0) return;
    setRunningBulk(true);
    try {
      await action.onRun(selectedRows);
      setSelectedIds(new Set());
    } finally {
      setRunningBulk(false);
    }
  }

  const startItem = sortedRows.length === 0 ? 0 : (safePage - 1) * pageSize + 1;
  const endItem = Math.min(safePage * pageSize, sortedRows.length);
  const countLabel =
    totalCount != null && totalCount !== rows.length
      ? `${rows.length} sur ${totalCount}`
      : `${rows.length} résultat${rows.length > 1 ? "s" : ""}`;

  return (
    <section className={`card full-table-card dt-card dt-${density}`}>
      <div className="list-toolbar dt-toolbar">
        <div className="dt-title-group">
          <h2>{title}</h2>
          <span className="dt-count-pill">{loading ? "Chargement…" : countLabel}</span>
        </div>

        <div className="dt-controls">
          <label className="search-box dt-search">
            <SearchIcon size={15} />
            <input
              aria-label={searchAriaLabel}
              placeholder={searchPlaceholder}
              value={searchQuery}
              onChange={(event) => onSearchChange(event.target.value)}
            />
            {searchQuery && (
              <button
                type="button"
                className="dt-clear-search"
                aria-label="Effacer la recherche"
                onClick={() => onSearchChange("")}
              >
                <XIcon size={13} />
              </button>
            )}
          </label>

          <div className="dt-density" role="group" aria-label="Densité du tableau">
            <button
              type="button"
              className={density === "comfort" ? "active" : ""}
              onClick={() => setDensity("comfort")}
            >
              Confort
            </button>
            <button
              type="button"
              className={density === "compact" ? "active" : ""}
              onClick={() => setDensity("compact")}
            >
              Compact
            </button>
          </div>

          <button
            type="button"
            className="dt-export-btn"
            disabled={loading || sortedRows.length === 0}
            onClick={exportCsv}
            title="Exporter les lignes affichées en CSV"
          >
            <DownloadIcon size={14} />
            <span>Exporter CSV</span>
          </button>
        </div>
      </div>

      {filters && <div className="catalog-filters dt-filters">{filters}</div>}

      {hasBulk && selectedIds.size > 0 && (
        <div className="dt-bulk-bar" role="region" aria-label="Actions groupées">
          <span className="dt-bulk-count">
            <strong>{selectedIds.size}</strong> élément{selectedIds.size > 1 ? "s" : ""} sélectionné{selectedIds.size > 1 ? "s" : ""}
          </span>
          <div className="dt-bulk-actions">
            {bulkActions!.map((action) => (
              <button
                key={action.label}
                type="button"
                disabled={runningBulk}
                className={`table-action ${action.tone ?? ""}`}
                onClick={() => runBulkAction(action)}
              >
                {action.label}
              </button>
            ))}
            <button
              type="button"
              className="dt-bulk-clear"
              onClick={() => setSelectedIds(new Set())}
            >
              Tout désélectionner
            </button>
          </div>
        </div>
      )}

      {loading ? (
        <div className="empty-state">{loadingLabel}</div>
      ) : sortedRows.length === 0 ? (
        <div className="empty-state">{emptyLabel}</div>
      ) : (
        <>
          <div className="table-wrap dt-scroll">
            <table className="dt-table">
              <thead>
                <tr>
                  {hasBulk && (
                    <th className="dt-check-col">
                      <input
                        type="checkbox"
                        aria-label="Tout sélectionner sur cette page"
                        checked={allPageSelected}
                        ref={(el) => {
                          if (el) el.indeterminate = somePageSelected;
                        }}
                        onChange={toggleAllOnPage}
                      />
                    </th>
                  )}
                  {columns.map((column) => {
                    const isSorted = sortKey === column.key;
                    const ariaSort = column.sortValue
                      ? isSorted
                        ? sortDir === "asc"
                          ? "ascending"
                          : "descending"
                        : "none"
                      : undefined;
                    return (
                      <th
                        key={column.key}
                        aria-sort={ariaSort}
                        className={column.align === "right" ? "dt-align-right" : undefined}
                      >
                        {column.sortValue ? (
                          <button
                            type="button"
                            className={`dt-sort-btn${isSorted ? " sorted" : ""}`}
                            onClick={() => toggleSort(column.key)}
                          >
                            <span>{column.header}</span>
                            {isSorted ? (
                              sortDir === "asc" ? (
                                <ArrowUpIcon size={13} />
                              ) : (
                                <ArrowDownIcon size={13} />
                              )
                            ) : (
                              <ArrowUpDownIcon size={13} />
                            )}
                          </button>
                        ) : (
                          column.header
                        )}
                      </th>
                    );
                  })}
                </tr>
              </thead>
              <tbody>
                {pagedRows.map((row) => {
                  const id = getRowId(row);
                  const isSelected = selectedIds.has(id);
                  return (
                    <tr key={id} className={isSelected ? "dt-row-selected" : undefined}>
                      {hasBulk && (
                        <td className="dt-check-col">
                          <input
                            type="checkbox"
                            aria-label="Sélectionner cette ligne"
                            checked={isSelected}
                            onChange={() => toggleRow(id)}
                          />
                        </td>
                      )}
                      {columns.map((column) => (
                        <td
                          key={column.key}
                          className={column.align === "right" ? "dt-align-right" : undefined}
                        >
                          {column.render(row)}
                        </td>
                      ))}
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>

          <div className="dt-footer">
            <div className="dt-footer-info">
              Affichage <strong>{startItem}–{endItem}</strong> sur <strong>{sortedRows.length}</strong>
            </div>

            <div className="dt-footer-controls">
              <label className="dt-pagesize">
                <span>Lignes</span>
                <select
                  aria-label="Lignes par page"
                  value={pageSize}
                  onChange={(event) => setPageSize(Number(event.target.value))}
                >
                  <option value={10}>10</option>
                  <option value={25}>25</option>
                  <option value={50}>50</option>
                </select>
              </label>

              <div className="dt-pagination" role="navigation" aria-label="Pagination">
                <button
                  type="button"
                  className="dt-page-btn"
                  disabled={safePage <= 1}
                  aria-label="Page précédente"
                  onClick={() => setPage((p) => Math.max(1, p - 1))}
                >
                  <ChevronLeftIcon size={14} />
                </button>
                <span className="dt-page-indicator">
                  Page <strong>{safePage}</strong> / {totalPages}
                </span>
                <button
                  type="button"
                  className="dt-page-btn"
                  disabled={safePage >= totalPages}
                  aria-label="Page suivante"
                  onClick={() => setPage((p) => Math.min(totalPages, p + 1))}
                >
                  <ChevronRightIcon size={14} />
                </button>
              </div>
            </div>
          </div>
        </>
      )}
    </section>
  );
}
