<template>
  <!-- Dev-only floating switcher, mounted outside the app tree (index.ts).
       Collapsed it is a thin tab on the right edge, mid-height, where it
       covers neither the top bar nor the composer. The two forms position
       themselves: a transformed wrapper would become the containing block of
       the docked panel. -->
  <div
    v-if="isMobile"
    data-mobile-direction-switcher
  >
    <button
      v-if="!open"
      type="button"
      class="fixed right-0 top-1/2 z-(--z-top) flex h-14 w-5 -translate-y-1/2 cursor-pointer items-center justify-center rounded-l-md bg-foreground text-background opacity-40"
      aria-label="Mobile direction"
      @click="open = true"
    >
      <Palette class="size-3" />
    </button>
    <!-- Open, the panel docks to the bottom and scrolls, so the page above
         stays visible while a value is being compared. -->
    <div
      v-else
      class="fixed inset-x-2 bottom-2 z-(--z-top) flex max-h-[42dvh] flex-col gap-3 overflow-y-auto rounded-menu-shell border border-border bg-popover p-3 text-popover-foreground shadow-(--shadow-dropdown)"
    >
      <div class="flex items-center justify-between">
        <span class="text-label font-medium">Mobile direction</span>
        <Button
          variant="ghost"
          size="icon-sm"
          aria-label="Close"
          @click="open = false"
        >
          <X />
        </Button>
      </div>
      <div
        v-for="axis in phoneSpecAxes"
        :key="axis.key"
        class="flex items-center justify-between gap-3"
      >
        <span class="shrink-0 text-body text-muted-foreground">{{ axis.label }}</span>
        <SegmentedControl
          :model-value="phoneSpec[axis.key]"
          :items="axis.choices.map(choice => ({ value: choice.value, label: choice.label }))"
          :aria-label="axis.label"
          @update:model-value="(value) => phoneSpec[axis.key] = String(value)"
        />
      </div>
      <div class="flex flex-col gap-1.5">
        <span class="text-body text-muted-foreground">Visual</span>
        <SegmentedControl
          v-model="direction"
          :items="directionItems"
          aria-label="Visual direction"
        />
      </div>
      <div class="flex flex-col gap-1.5">
        <span class="text-body text-muted-foreground">Sent bubble</span>
        <SegmentedControl
          v-model="bubbleMotion"
          :items="bubbleItems"
          aria-label="Sent bubble"
        />
        <p class="text-label text-muted-foreground">
          How the message you just sent appears in the chat. Current: it is
          simply there. Spring: it starts at 85% of its size and springs to full
          size.
        </p>
      </div>
      <p class="border-t border-border pt-2 text-label text-muted-foreground">
        Fixed for now: press feedback is the Material Web ripple, and the main
        navigation is the two-page pager.
      </p>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { Palette, X } from 'lucide-vue-next'
import { Button, SegmentedControl } from '@felinic/ui'
import { useIsMobile } from '@/composables/useIsMobile'
import { bubbleMotion, bubbleMotions, direction, mobileDirections, phoneSpec, phoneSpecAxes, type BubbleMotion, type MobileDirection } from './state'

const isMobile = useIsMobile()
const open = ref(false)
const directionItems = mobileDirections.map(option => ({ ...option })) as { value: MobileDirection, label: string }[]
const bubbleItems = bubbleMotions.map(option => ({ ...option })) as { value: BubbleMotion, label: string }[]
</script>
