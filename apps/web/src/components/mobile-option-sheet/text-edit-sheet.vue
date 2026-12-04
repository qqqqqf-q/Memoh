<script setup lang="ts">
import { Button, Input, Sheet, SheetContent, SheetTitle } from '@felinic/ui'
import { ref, watch } from 'vue'
import { triggerIosHaptic } from '@/shells/mobile/ios-chat-extensions'

const props = defineProps<{
  open: boolean
  title: string
  modelValue: string
  placeholder?: string
  monospace?: boolean
  cancelLabel: string
  saveLabel: string
  resetLabel: string
}>()

const emit = defineEmits<{
  'update:open': [value: boolean]
  'save': [value: string]
}>()

const draft = ref(props.modelValue)

watch(() => props.open, (isOpen) => {
  if (isOpen) {
    draft.value = props.modelValue
  }
})

function onSave() {
  triggerIosHaptic('light')
  emit('save', draft.value)
  emit('update:open', false)
}

function onReset() {
  triggerIosHaptic('selection')
  draft.value = ''
  emit('save', '')
  emit('update:open', false)
}
</script>

<template>
  <Sheet
    :open="open"
    @update:open="(value) => emit('update:open', value)"
  >
    <SheetContent
      side="bottom"
      hide-close
      class="gap-0 rounded-t-xl border-t border-border bg-card px-5 pt-2 pb-[calc(env(safe-area-inset-bottom)+1.25rem)]"
    >
      <div
        aria-hidden="true"
        class="mx-auto mb-3 h-1 w-9 rounded-full bg-border"
      />

      <SheetTitle class="pb-4 text-title font-semibold text-foreground">
        {{ title }}
      </SheetTitle>

      <Input
        :model-value="draft"
        :placeholder="placeholder"
        :class="monospace ? 'font-mono' : ''"
        @update:model-value="(v) => draft = String(v)"
        @keydown.enter="onSave"
      />

      <div class="mt-4 flex items-center justify-between gap-2">
        <Button
          v-if="modelValue || draft"
          type="button"
          variant="ghost"
          @click="onReset"
        >
          {{ resetLabel }}
        </Button>
        <div
          v-else
          aria-hidden="true"
        />
        <div class="flex items-center gap-2">
          <Button
            type="button"
            variant="outline"
            @click="emit('update:open', false)"
          >
            {{ cancelLabel }}
          </Button>
          <Button
            type="button"
            @click="onSave"
          >
            {{ saveLabel }}
          </Button>
        </div>
      </div>
    </SheetContent>
  </Sheet>
</template>
