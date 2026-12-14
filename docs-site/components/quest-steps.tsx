"use client";

import { CheckIcon, ChevronRightIcon, CircleIcon } from "lucide-react";
import { Badge } from "@/components/ui/badge";
import { cn } from "@/lib/utils";
import type { Entity, ItemStack, QuestStep } from "@/lib/types";
import { GotoButton } from "./goto-button";
import { useDevLink, useWorld } from "./providers";
import { EntityLink } from "./value-view";

const stacks = (list: ItemStack[]) => list.map((s) => (
  <Badge key={s.item} variant="outline">{s.item ? <EntityLink id={s.item} /> : "?"} ×{s.amount}</Badge>
));

/** Los pasos de una quest con requisitos y efectos. Con el juego conectado marca el avance. */
export function QuestSteps({ quest }: { quest: Entity }) {
  const { game } = useDevLink();
  const { world } = useWorld();
  const steps = (quest.steps as QuestStep[]) ?? [];
  const live = game?.quest_status[quest.id];
  const done = live?.done_steps ?? 0;

  return (
    <ol className="space-y-3">
      {steps.map((step, i) => {
        const state = !live ? "unknown" : i < done ? "done" : i === done ? "current" : "pending";
        return (
          <li key={step.step_id} className={cn("rounded-lg border p-3", state === "current" && "border-primary/60 bg-primary/5", state === "done" && "opacity-70")}>
            <div className="flex items-start gap-3">
              <div className="mt-0.5">
                {state === "done" ? <CheckIcon className="size-4 text-emerald-500" /> : state === "current" ? <ChevronRightIcon className="size-4 text-primary" /> : <CircleIcon className="size-4 text-muted-foreground" />}
              </div>
              <div className="min-w-0 flex-1 space-y-2">
                <div className="flex flex-wrap items-center gap-2">
                  <span className="font-mono text-sm">{step.step_id}</span>
                  {state === "current" && <Badge>paso actual</Badge>}
                  {state === "done" && <Badge variant="secondary">completo</Badge>}
                </div>
                {step.description && <p className="text-sm">{step.description}</p>}
                <div className="flex flex-wrap items-center gap-1.5 text-xs">
                  {step.requires_flags.map((f) => <Badge key={f} variant="outline" className="font-mono">requiere {f}</Badge>)}
                  {step.requires_items.length > 0 && <span className="text-muted-foreground">requiere</span>}
                  {stacks(step.requires_items)}
                  {step.set_flags.map((f) => <Badge key={f} variant="secondary" className="font-mono">+ {f}</Badge>)}
                  {step.give.length > 0 && <span className="text-muted-foreground">da</span>}
                  {stacks(step.give)}
                  {step.take.length > 0 && <span className="text-muted-foreground">quita</span>}
                  {stacks(step.take)}
                </div>
                {step.anchor && world && (
                  <div className="flex items-center gap-3 text-sm">
                    <EntityLink id={step.anchor} />
                    <GotoButton id={step.anchor} size="xs" />
                  </div>
                )}
              </div>
            </div>
          </li>
        );
      })}
    </ol>
  );
}
