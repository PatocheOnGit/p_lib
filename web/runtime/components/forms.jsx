import { useEffect, useRef, useState, useId } from "preact/hooks";
import { cx, Icon } from "./basic.jsx";

export function Field({ label, hint, error, id, children, inline }) {
	return (
		<div class={cx("pl-field", inline && "pl-field-inline", error && "pl-field-error")}>
			{label && <label for={id} class="pl-label">{label}</label>}
			{children}
			{error ? <span class="pl-hint pl-tone-danger">{error}</span> : hint && <span class="pl-hint">{hint}</span>}
		</div>
	);
}

export function TextField({ label, hint, error, value = "", onInput, onEnter, placeholder, type = "text", maxLength = 256, disabled, icon, autoFocus, multiline, rows = 3 }) {
	const id = useId();
	const ref = useRef(null);
	useEffect(() => { if (autoFocus && ref.current) ref.current.focus(); }, []);
	const common = {
		id, ref, value, placeholder, disabled, maxLength,
		class: cx("pl-input", icon && "pl-input-with-icon"),
		onInput: (e) => onInput && onInput(e.currentTarget.value),
		onKeyDown: (e) => { if (e.key === "Enter" && !multiline && onEnter) onEnter(e.currentTarget.value); },
		spellcheck: false,
	};
	return (
		<Field label={label} hint={hint} error={error} id={id}>
			<div class="pl-input-wrap">
				{icon && <Icon name={icon} size={16} class="pl-input-icon" />}
				{multiline ? <textarea rows={rows} {...common} /> : <input type={type === "password" ? "password" : type === "number" ? "number" : "text"} {...common} />}
			</div>
		</Field>
	);
}

export function Toggle({ checked, onChange, label, disabled }) {
	return (
		<label class={cx("pl-toggle", disabled && "pl-disabled")}>
			<input type="checkbox" checked={!!checked} disabled={disabled} onChange={(e) => onChange && onChange(e.currentTarget.checked)} />
			<span class="pl-toggle-track"><span class="pl-toggle-thumb" /></span>
			{label && <span>{label}</span>}
		</label>
	);
}

export function Checkbox({ checked, onChange, label, disabled }) {
	return (
		<label class={cx("pl-check", disabled && "pl-disabled")}>
			<input type="checkbox" checked={!!checked} disabled={disabled} onChange={(e) => onChange && onChange(e.currentTarget.checked)} />
			<span class="pl-check-box" />
			{label && <span>{label}</span>}
		</label>
	);
}

export function Slider({ label, value = 0, min = 0, max = 100, step = 1, onChange, onCommit, format, disabled }) {
	const id = useId();
	const pct = ((value - min) / (max - min || 1)) * 100;
	return (
		<Field label={label} id={id}>
			<div class="pl-slider">
				<input id={id} type="range" min={min} max={max} step={step} value={value} disabled={disabled} style={{ "--pl-fill": pct + "%" }}
					onInput={(e) => onChange && onChange(Number(e.currentTarget.value))}
					onChange={(e) => onCommit && onCommit(Number(e.currentTarget.value))} />
				<span class="pl-slider-value">{format ? format(value) : value}</span>
			</div>
		</Field>
	);
}

export function Select({ label, options = [], value, onChange, placeholder = "", disabled }) {
	const id = useId();
	const [open, setOpen] = useState(false);
	const [active, setActive] = useState(0);
	const root = useRef(null);
	const current = options.find((o) => o.value === value);
	useEffect(() => {
		if (!open) return;
		const close = (e) => { if (root.current && !root.current.contains(e.target)) setOpen(false); };
		document.addEventListener("mousedown", close);
		return () => document.removeEventListener("mousedown", close);
	}, [open]);
	const choose = (option) => {
		setOpen(false);
		if (option && onChange) onChange(option.value);
	};
	const onKeyDown = (e) => {
		if (disabled) return;
		if (!open && (e.key === "Enter" || e.key === " " || e.key === "ArrowDown")) {
			e.preventDefault();
			setActive(Math.max(0, options.indexOf(current)));
			setOpen(true);
		} else if (open) {
			if (e.key === "Escape") { e.preventDefault(); setOpen(false); }
			else if (e.key === "ArrowDown") { e.preventDefault(); setActive((a) => Math.min(options.length - 1, a + 1)); }
			else if (e.key === "ArrowUp") { e.preventDefault(); setActive((a) => Math.max(0, a - 1)); }
			else if (e.key === "Enter") { e.preventDefault(); choose(options[active]); }
		}
	};
	return (
		<Field label={label} id={id}>
			<div class={cx("pl-select", open && "pl-open", disabled && "pl-disabled")} ref={root}>
				<button id={id} type="button" class="pl-input pl-select-button" disabled={disabled} onClick={() => setOpen(!open)} onKeyDown={onKeyDown}>
					<span>{current ? current.label : placeholder}</span>
					<span class="pl-chevron" />
				</button>
				{open && (
					<ul class="pl-select-list" role="listbox">
						{options.map((o, i) => (
							<li key={o.value} role="option" class={cx(i === active && "pl-active", o.value === value && "pl-selected")} onMouseEnter={() => setActive(i)} onMouseDown={(e) => { e.preventDefault(); choose(o); }}>
								{o.icon && <Icon name={o.icon} size={16} />}
								{o.label}
							</li>
						))}
					</ul>
				)}
			</div>
		</Field>
	);
}

export function Tabs({ tabs = [], value, onChange }) {
	const onKeyDown = (e) => {
		const i = tabs.findIndex((tab) => tab.id === value);
		if (e.key === "ArrowRight" && i < tabs.length - 1) onChange(tabs[i + 1].id);
		if (e.key === "ArrowLeft" && i > 0) onChange(tabs[i - 1].id);
	};
	return (
		<div class="pl-tabs" role="tablist" onKeyDown={onKeyDown}>
			{tabs.map((tab) => (
				<button key={tab.id} type="button" role="tab" aria-selected={tab.id === value} class={cx("pl-tab", tab.id === value && "pl-active")} onClick={() => onChange && onChange(tab.id)}>
					{tab.icon && <Icon name={tab.icon} size={16} />}
					<span>{tab.label}</span>
					{tab.badge !== undefined && <span class="pl-tab-badge">{tab.badge}</span>}
				</button>
			))}
		</div>
	);
}

export function Modal({ open, title, onClose, actions, children, width = 28 }) {
	const box = useRef(null);
	useEffect(() => {
		if (!open) return;
		const previous = document.activeElement;
		const onKey = (e) => { if (e.key === "Escape" && onClose) { e.preventDefault(); onClose(); } };
		document.addEventListener("keydown", onKey);
		const first = box.current && box.current.querySelector("button, input, textarea, [tabindex]");
		if (first) first.focus();
		return () => {
			document.removeEventListener("keydown", onKey);
			if (previous && previous.focus) previous.focus();
		};
	}, [open]);
	if (!open) return null;
	return (
		<div class="pl-modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget && onClose) onClose(); }}>
			<div class="pl-modal" role="dialog" ref={box} style={{ width: width + "rem" }}>
				{title && <h3 class="pl-modal-title">{title}</h3>}
				<div class="pl-modal-body">{children}</div>
				{actions && <div class="pl-modal-actions">{actions}</div>}
			</div>
		</div>
	);
}
