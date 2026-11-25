import { useEffect, useRef, useState } from 'react';
import { Info } from 'lucide-react';

export interface InfoTooltipProps {
  title: string;
  formula?: string;
  lines?: string[];
  ariaLabel?: string;
}

/**
 * Accessible ℹ️ calculation breakdown popover used across Admin Spreadsheet,
 * Reception Check-out, Points Control, Cashier, Money Balance, and Participant Portal.
 */
export function InfoTooltip({ title, formula, lines, ariaLabel }: InfoTooltipProps) {
  const [open, setOpen] = useState(false);
  const [pos, setPos] = useState<{ top: number; left: number }>({ top: 0, left: 0 });
  const btnRef = useRef<HTMLButtonElement>(null);
  const popRef = useRef<HTMLDivElement>(null);

  const toggle = () => {
    if (!open && btnRef.current) {
      const rect = btnRef.current.getBoundingClientRect();
      const width = Math.min(340, window.innerWidth - 24);
      let left = rect.left + rect.width / 2 - width / 2;
      left = Math.max(12, Math.min(left, window.innerWidth - width - 12));
      const top = rect.bottom + 8 + 180 > window.innerHeight ? Math.max(12, rect.top - 165) : rect.bottom + 8;
      setPos({ top, left });
    }
    setOpen((prev) => !prev);
  };

  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setOpen(false);
    };
    const onClick = (e: MouseEvent) => {
      if (
        popRef.current &&
        !popRef.current.contains(e.target as Node) &&
        btnRef.current &&
        !btnRef.current.contains(e.target as Node)
      ) {
        setOpen(false);
      }
    };
    window.addEventListener('keydown', onKey);
    window.addEventListener('mousedown', onClick);
    return () => {
      window.removeEventListener('keydown', onKey);
      window.removeEventListener('mousedown', onClick);
    };
  }, [open]);

  return (
    <span className="info-tip-anchor">
      <button
        ref={btnRef}
        type="button"
        className="info-tip-btn"
        aria-label={ariaLabel ?? `Explicație calcul: ${title}`}
        aria-expanded={open}
        onClick={(e) => {
          e.stopPropagation();
          toggle();
        }}
      >
        <Info size={14} />
      </button>
      {open && (
        <div
          ref={popRef}
          className="info-tip-popover"
          role="dialog"
          style={{ top: pos.top, left: pos.left }}
          onClick={(e) => e.stopPropagation()}
        >
          <div className="info-tip-title">{title}</div>
          {formula && <div className="info-tip-formula">{formula}</div>}
          {lines && lines.length > 0 && (
            <ul className="info-tip-list">
              {lines.map((line, i) => (
                <li key={i}>{line}</li>
              ))}
            </ul>
          )}
        </div>
      )}
    </span>
  );
}
