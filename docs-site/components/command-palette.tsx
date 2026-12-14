"use client";

import { useMemo, useState } from "react";
import { useRouter } from "next/navigation";
import { Command, CommandDialog, CommandEmpty, CommandGroup, CommandInput, CommandItem, CommandList } from "@/components/ui/command";
import { TYPE_LABELS, typeOf } from "@/lib/data";
import { matches } from "@/lib/search";
import { useWorld } from "./providers";

/** Buscador global (⌘K / Ctrl+K). Busca por id o nombre, sin importar tildes ni mayúsculas. */
export function CommandPalette({ open, onOpenChange }: { open: boolean; onOpenChange: (open: boolean) => void }) {
  const { world } = useWorld();
  const router = useRouter();
  const [query, setQuery] = useState("");

  const setOpen = (next: boolean) => {
    if (!next) setQuery("");
    onOpenChange(next);
  };

  const groups = useMemo(() => {
    if (!world) return [];
    const all: { id: string; name: string }[] = [
      ...Object.values(world.content.entities).map((e) => ({ id: e.id, name: e.display_name })),
      ...Object.keys(world.content.dialogues).map((id) => ({ id, name: "" })),
      ...Object.keys(world.manifest.anchors).map((id) => ({ id, name: "" })),
      ...Object.keys(world.manifest.zones)
        .filter((id) => !(id in world.content.entities))
        .map((id) => ({ id, name: "" })),
    ];
    const found = all.filter((x) => matches(query, x.id, x.name)).slice(0, 60);
    const byType = new Map<string, typeof found>();
    for (const x of found) {
      const t = typeOf(x.id);
      byType.set(t, [...(byType.get(t) ?? []), x]);
    }
    return [...byType.entries()];
  }, [world, query]);

  return (
    <CommandDialog open={open} onOpenChange={setOpen} title="Buscar" description="Buscar entidades, anchors y zonas">
      <Command shouldFilter={false}>
        <CommandInput value={query} onValueChange={setQuery} placeholder="Buscar por id o nombre…" />
        <CommandList>
          <CommandEmpty>Sin resultados.</CommandEmpty>
          {groups.map(([type, items]) => (
            <CommandGroup key={type} heading={TYPE_LABELS[type] ?? type}>
              {items.map((x) => (
                <CommandItem
                  key={x.id}
                  value={x.id}
                  onSelect={() => { setOpen(false); router.push(`/entity/?id=${encodeURIComponent(x.id)}`); }}
                >
                  <span className="font-medium">{x.name || x.id}</span>
                  {x.name && <span className="ml-2 font-mono text-xs text-muted-foreground">{x.id}</span>}
                </CommandItem>
              ))}
            </CommandGroup>
          ))}
        </CommandList>
      </Command>
    </CommandDialog>
  );
}
