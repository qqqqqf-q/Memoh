<template>
  <PageShell :title="t('settings.appearance.title')">
    <!-- Mobile settings layout: restrained 16px hairline cards, inset dividers,
         mutually-exclusive anchored Select menus (auto-dismissed on scroll),
         and interactive Switch rows with press-stretch + Android/iOS haptics. -->
    <div
      v-if="isMobile"
      class="space-y-5"
    >
      <!-- Group 1: Theme + Color Scheme + Language -->
      <section>
        <h2 class="px-4 pb-1.5 text-label font-medium text-muted-foreground">
          {{ t('settings.appearance.interface') }}
        </h2>
        <div data-cg-card>
          <div data-cg-row>
            <Select
              :open="openSelectId === 'theme'"
              :model-value="theme"
              @update:open="(v) => setOpenSelect('theme', v)"
              @update:model-value="(value) => value && pickMobileTheme(value as ThemePreference)"
            >
              <SelectTrigger
                data-cg-select-trigger
                class="w-full justify-between px-4 py-2.5 text-left"
              >
                <span class="min-w-0 truncate text-control font-medium text-foreground">
                  {{ t('settings.theme') }}
                </span>
                <span class="ml-auto shrink-0 text-control font-normal text-muted-foreground">
                  {{ currentThemeLabel }}
                </span>
                <span
                  data-cg-select-chevron
                  data-press-surface
                  aria-hidden="true"
                >
                  <ChevronDown />
                </span>
              </SelectTrigger>
              <SelectContent
                data-cg-select-content
                align="end"
                :side-offset="6"
                :align-offset="0"
                class="min-w-44"
              >
                <SelectItem
                  v-for="item in mobileThemeOptions"
                  :key="item.value"
                  :value="item.value"
                  data-press-none
                >
                  {{ item.label }}
                </SelectItem>
              </SelectContent>
            </Select>
          </div>

          <div data-cg-row>
            <Select
              :open="openSelectId === 'colorScheme'"
              :model-value="colorScheme"
              @update:open="(v) => setOpenSelect('colorScheme', v)"
              @update:model-value="(value) => value && pickMobileColorScheme(value as ColorSchemeId)"
            >
              <SelectTrigger
                data-cg-select-trigger
                class="w-full justify-between px-4 py-2.5 text-left"
              >
                <span class="min-w-0 truncate text-control font-medium text-foreground">
                  {{ t('settings.appearance.colorScheme') }}
                </span>
                <span class="ml-auto flex min-w-0 shrink-0 items-center gap-2 text-control font-normal text-muted-foreground">
                  <span
                    class="flex size-5 shrink-0 items-center justify-center rounded-sm border-1 border-border text-caption font-semibold"
                    :style="{ backgroundColor: previewSwatches(currentColorScheme)[0] }"
                  >
                    <span :style="{ color: previewSwatches(currentColorScheme)[4] }">Aa</span>
                  </span>
                  <span class="max-w-28 truncate">{{ t(currentColorScheme.labelKey) }}</span>
                </span>
                <span
                  data-cg-select-chevron
                  data-press-surface
                  aria-hidden="true"
                >
                  <ChevronDown />
                </span>
              </SelectTrigger>
              <SelectContent
                data-cg-select-content
                align="end"
                :side-offset="6"
                :align-offset="0"
                class="min-w-52"
              >
                <SelectItem
                  v-for="scheme in colorSchemes"
                  :key="scheme.id"
                  :value="scheme.id"
                  data-press-none
                >
                  <span class="flex min-w-0 items-center gap-2.5">
                    <span
                      class="flex size-5 shrink-0 items-center justify-center rounded-sm border-1 border-border text-caption font-semibold"
                      :style="{ backgroundColor: previewSwatches(scheme)[0] }"
                    >
                      <span :style="{ color: previewSwatches(scheme)[4] }">Aa</span>
                    </span>
                    <span class="truncate">{{ t(scheme.labelKey) }}</span>
                  </span>
                </SelectItem>
              </SelectContent>
            </Select>
          </div>

          <div data-cg-row>
            <Select
              :open="openSelectId === 'language'"
              :model-value="language"
              @update:open="(v) => setOpenSelect('language', v)"
              @update:model-value="(value) => value && pickMobileLanguage(value as Locale)"
            >
              <SelectTrigger
                data-cg-select-trigger
                class="w-full justify-between px-4 py-2.5 text-left"
              >
                <span class="min-w-0 truncate text-control font-medium text-foreground">
                  {{ t('settings.language') }}
                </span>
                <span class="ml-auto shrink-0 text-control font-normal text-muted-foreground">
                  {{ currentLanguageLabel }}
                </span>
                <span
                  data-cg-select-chevron
                  data-press-surface
                  aria-hidden="true"
                >
                  <ChevronDown />
                </span>
              </SelectTrigger>
              <SelectContent
                data-cg-select-content
                align="end"
                :side-offset="6"
                :align-offset="0"
                class="min-w-44"
              >
                <SelectItem
                  v-for="option in LOCALE_OPTIONS"
                  :key="option.value"
                  :value="option.value"
                  data-press-none
                >
                  {{ option.label }}
                </SelectItem>
              </SelectContent>
            </Select>
          </div>
        </div>
      </section>

      <!-- Group 2: Toggles (interactive Switches you can test directly) -->
      <section>
        <div data-cg-card>
          <!-- Real interactive switch 1: Show examples in sidebar -->
          <div
            data-cg-row
            data-mobile-pressable
            class="flex cursor-pointer items-center justify-between gap-4 px-4 py-3"
            @click="toggleMobileExamplesEntry"
          >
            <div class="min-w-0 flex-1">
              <div class="text-control font-medium text-foreground">
                {{ t('settings.appearance.showExamplesEntry') }}
              </div>
              <p class="mt-0.5 text-body text-muted-foreground">
                {{ t('settings.appearance.showExamplesEntryDescription') }}
              </p>
            </div>
            <button
              v-press-state
              type="button"
              role="switch"
              data-cg-switch
              :data-state="!sidebarEntryHidden ? 'checked' : 'unchecked'"
              :aria-checked="!sidebarEntryHidden"
              :aria-label="t('settings.appearance.showExamplesEntry')"
              @click.stop="toggleMobileExamplesEntry"
            >
              <span data-cg-switch-thumb />
            </button>
          </div>

          <!-- Interactive mock switch 2: Haptic feedback test switch -->
          <div
            data-cg-row
            data-mobile-pressable
            class="flex cursor-pointer items-center justify-between gap-4 px-4 py-3"
            @click="toggleMockHapticSwitch"
          >
            <div class="min-w-0 flex-1">
              <div class="text-control font-medium text-foreground">
                Touch Haptics (Mock Switch)
              </div>
              <p class="mt-0.5 text-body text-muted-foreground">
                Tap or press-and-hold to test mobile switch stretch &amp; toggle feel.
              </p>
            </div>
            <button
              v-press-state
              type="button"
              role="switch"
              data-cg-switch
              :data-state="mockSwitchEnabled ? 'checked' : 'unchecked'"
              :aria-checked="mockSwitchEnabled"
              aria-label="Touch Haptics (Mock Switch)"
              @click.stop="toggleMockHapticSwitch"
            >
              <span data-cg-switch-thumb />
            </button>
          </div>

          <!-- Notifications row (only interactive when supported) -->
          <div
            v-if="notifications.supported"
            data-cg-row
            :data-mobile-pressable="!notifications.pending || undefined"
            class="flex items-center justify-between gap-4 px-4 py-3"
            :class="!notifications.pending ? 'cursor-pointer' : 'opacity-60'"
            @click="toggleMobileNotifications"
          >
            <span class="min-w-0 truncate text-control font-medium text-foreground">
              {{ notificationTitle }}
            </span>
            <button
              v-press-state
              type="button"
              role="switch"
              data-cg-switch
              :data-state="notifications.active ? 'checked' : 'unchecked'"
              :aria-checked="notifications.active"
              :aria-label="notificationTitle"
              :disabled="notifications.pending"
              @click.stop="toggleMobileNotifications"
            >
              <span data-cg-switch-thumb />
            </button>
          </div>
        </div>
      </section>

      <!-- Group 3: Typography -->
      <section>
        <h2 class="px-4 pb-1.5 text-label font-medium text-muted-foreground">
          {{ t('settings.appearance.typography') }}
        </h2>
        <div data-cg-card>
          <div
            data-cg-row
            class="px-4 py-3.5"
          >
            <div class="mb-1.5 flex items-center justify-between gap-3">
              <label
                for="mobile-ui-font-size"
                class="text-control font-medium text-foreground"
              >
                {{ t('settings.appearance.uiFontSize') }}
              </label>
              <span class="text-control font-normal tabular-nums text-muted-foreground">
                {{ uiFontSizePx }}px
              </span>
            </div>
            <input
              id="mobile-ui-font-size"
              type="range"
              min="12"
              max="20"
              step="1"
              data-cg-slider
              :value="uiFontSizePx"
              :style="{ '--slider-pct': `${uiFontSizePct}%` }"
              @input="onMobileUiFontSlider"
            >
          </div>

          <div
            data-cg-row
            class="px-4 py-3.5"
          >
            <div class="mb-1.5 flex items-center justify-between gap-3">
              <label
                for="mobile-code-font-size"
                class="text-control font-medium text-foreground"
              >
                {{ t('settings.appearance.codeFontSize') }}
              </label>
              <span class="text-control font-normal tabular-nums text-muted-foreground">
                {{ codeFontSizePx }}px
              </span>
            </div>
            <input
              id="mobile-code-font-size"
              type="range"
              min="11"
              max="20"
              step="1"
              data-cg-slider
              :value="codeFontSizePx"
              :style="{ '--slider-pct': `${codeFontSizePct}%` }"
              @input="onMobileCodeFontSlider"
            >
          </div>

          <button
            type="button"
            data-cg-row
            data-mobile-pressable
            class="flex w-full items-center justify-between gap-3 px-4 py-3 text-left"
            @click="uiFontSheetOpen = true"
          >
            <span class="min-w-0 shrink-0 text-control font-medium text-foreground">
              {{ t('settings.appearance.uiFontFamily') }}
            </span>
            <span class="flex min-w-0 items-center gap-1.5 text-control font-normal text-muted-foreground">
              <span
                class="truncate"
                :class="uiFontFamily ? 'font-mono text-label text-foreground' : ''"
              >
                {{ uiFontFamily || t('settings.appearance.mermaidThemeAuto') }}
              </span>
              <ChevronRight class="size-4 shrink-0 text-muted-foreground" />
            </span>
          </button>

          <button
            type="button"
            data-cg-row
            data-mobile-pressable
            class="flex w-full items-center justify-between gap-3 px-4 py-3 text-left"
            @click="codeFontSheetOpen = true"
          >
            <span class="min-w-0 shrink-0 text-control font-medium text-foreground">
              {{ t('settings.appearance.codeFontFamily') }}
            </span>
            <span class="flex min-w-0 items-center gap-1.5 text-control font-normal text-muted-foreground">
              <span
                class="truncate"
                :class="codeFontFamily ? 'font-mono text-label text-foreground' : ''"
              >
                {{ codeFontFamily || t('settings.appearance.mermaidThemeAuto') }}
              </span>
              <ChevronRight class="size-4 shrink-0 text-muted-foreground" />
            </span>
          </button>
        </div>
      </section>

      <!-- Group 4: Advanced -->
      <section>
        <div data-cg-card>
          <button
            type="button"
            data-cg-row
            data-mobile-pressable
            class="flex w-full items-center justify-between gap-3 px-4 py-3 text-left"
            @click="advancedOpen = true"
          >
            <span class="flex min-w-0 items-center gap-2.5">
              <SlidersHorizontal class="size-4 shrink-0 text-foreground" />
              <span class="truncate text-control font-medium text-foreground">
                {{ t('settings.appearance.advanced') }}
              </span>
            </span>
            <ChevronRight class="size-4 shrink-0 text-muted-foreground" />
          </button>
        </div>
      </section>
    </div>

    <div
      v-else
      class="space-y-8"
    >
      <SettingsSection :title="t('settings.appearance.interface')">
        <SettingsRow :label="t('settings.language')">
          <Select
            :model-value="language"
            @update:model-value="(value) => value && setLanguage(value as Locale)"
          >
            <SelectTrigger class="min-w-32 sm:min-w-36">
              <SelectValue :placeholder="t('settings.languagePlaceholder')" />
            </SelectTrigger>
            <SelectContent
              align="end"
              :align-offset="0"
            >
              <SelectItem
                v-for="option in LOCALE_OPTIONS"
                :key="option.value"
                :value="option.value"
              >
                {{ option.label }}
              </SelectItem>
            </SelectContent>
          </Select>
        </SettingsRow>

        <SettingsRow :label="t('settings.theme')">
          <SegmentedControl
            :model-value="theme"
            :items="themeItems"
            :aria-label="t('settings.theme')"
            @update:model-value="(value) => setTheme(value as ThemePreference)"
          >
            <template #item="{ item }">
              <component
                :is="themeIcons[item.value]"
                class="size-4"
              />
            </template>
          </SegmentedControl>
        </SettingsRow>

        <SettingsRow :label="t('settings.appearance.colorScheme')">
          <Select
            :model-value="colorScheme"
            @update:model-value="(value) => value && setColorScheme(value as ColorSchemeId)"
          >
            <SelectTrigger
              class="min-w-32 max-w-44 sm:min-w-36 sm:max-w-none"
            >
              <span class="flex min-w-0 items-center gap-1.5">
                <span
                  class="flex size-5 shrink-0 items-center justify-center rounded-sm border border-border text-[10px] font-semibold"
                  :style="{ backgroundColor: previewSwatches(currentColorScheme)[0] }"
                >
                  <span :style="{ color: previewSwatches(currentColorScheme)[4] }">Aa</span>
                </span>
                <span class="truncate">
                  {{ t(currentColorScheme.labelKey) }}
                </span>
              </span>
            </SelectTrigger>
            <SelectContent
              align="end"
              :align-offset="0"
            >
              <SelectItem
                v-for="scheme in colorSchemes"
                :key="scheme.id"
                :value="scheme.id"
              >
                <span class="flex min-w-0 items-center gap-1.5">
                  <span
                    class="flex size-6 shrink-0 items-center justify-center rounded-sm border border-border text-[11px] font-semibold"
                    :style="{ backgroundColor: previewSwatches(scheme)[0] }"
                  >
                    <span :style="{ color: previewSwatches(scheme)[4] }">Aa</span>
                  </span>
                  <span class="truncate">
                    {{ t(scheme.labelKey) }}
                  </span>
                </span>
              </SelectItem>
            </SelectContent>
          </Select>
        </SettingsRow>

        <SettingsRow
          :label="notificationTitle"
          :description="notificationDescription"
        >
          <Switch
            :model-value="notifications.active"
            :disabled="!notifications.supported || notifications.pending"
            :aria-label="notificationTitle"
            @update:model-value="notifications.setEnabled"
          />
        </SettingsRow>
      </SettingsSection>

      <SettingsSection :title="t('settings.appearance.typography')">
        <SettingsRow
          :label="t('settings.appearance.uiFontSize')"
        >
          <!-- NumberField emits only on commit (blur/Enter/stepper); reka
               clamps to min/max first. An emptied field commits undefined,
               which the setters normalize back to the default size. -->
          <NumberField
            id="ui-font-size"
            :model-value="uiFontSizePx"
            :min="12"
            :max="20"
            :step="1"
            :placeholder="String(DEFAULT_UI_FONT_SIZE_PX)"
            disable-wheel-change
            class="w-32"
            @update:model-value="(value) => setUiFontSizePx(value ?? '')"
          />
        </SettingsRow>

        <SettingsRow
          :label="t('settings.appearance.codeFontSize')"
        >
          <NumberField
            id="code-font-size"
            :model-value="codeFontSizePx"
            :min="11"
            :max="20"
            :step="1"
            :placeholder="String(DEFAULT_CODE_FONT_SIZE_PX)"
            disable-wheel-change
            class="w-32"
            @update:model-value="(value) => setCodeFontSizePx(value ?? '')"
          />
        </SettingsRow>

        <SettingsRow
          :label="t('settings.appearance.uiFontFamily')"
          stack="sm"
        >
          <Input
            id="ui-font-family"
            :model-value="uiFontFamilyDraft"
            :placeholder="defaultUiFontFamily"
            class="w-full font-mono sm:w-48"
            @update:model-value="(value) => updateUiFontFamilyDraft(value)"
            @change="commitUiFontFamilyDraft"
            @blur="commitUiFontFamilyDraft"
            @keydown.enter="commitUiFontFamilyDraft"
          />
        </SettingsRow>

        <SettingsRow
          :label="t('settings.appearance.codeFontFamily')"
          stack="sm"
        >
          <Input
            id="code-font-family"
            :model-value="codeFontFamilyDraft"
            :placeholder="defaultCodeFontFamily"
            class="w-full font-mono sm:w-48"
            @update:model-value="(value) => updateCodeFontFamilyDraft(value)"
            @change="commitCodeFontFamilyDraft"
            @blur="commitCodeFontFamilyDraft"
            @keydown.enter="commitCodeFontFamilyDraft"
          />
        </SettingsRow>
      </SettingsSection>

      <!-- Rarely-touched code/diagram theming and auxiliary toggles live behind
           an ActionCard that opens a focused DIALOG — not a push-in sub-page. -->
      <ActionCard
        :title="t('settings.appearance.advanced')"
        @click="advancedOpen = true"
      >
        <template #icon>
          <SlidersHorizontal />
        </template>
      </ActionCard>
    </div>
  </PageShell>

  <!-- Code & diagrams dialog. DialogPanel (capped focused shell), NOT
       DialogScrollContent — that variant scrolls the whole overlay, so a tall
       dialog grows past the viewport and drags the PAGE scrollbar (rejected).
       Only the DialogBody row scrolls. Stays mounted outside any conditional
       so open/close never loses highlighter state. -->
  <Dialog v-model:open="advancedOpen">
    <DialogPanel>
      <DialogHeader>
        <DialogTitle>{{ t('settings.appearance.advanced') }}</DialogTitle>
      </DialogHeader>

      <DialogBody class="space-y-6">
        <SettingsRow
          class="mx-0 min-h-0 py-0"
          :divider="false"
          :label="t('settings.appearance.showExamplesEntry')"
          :description="t('settings.appearance.showExamplesEntryDescription')"
        >
          <Switch
            :model-value="!sidebarEntryHidden"
            @update:model-value="(value) => sidebarEntryHidden = !value"
          />
        </SettingsRow>

        <section class="space-y-3">
          <h3 class="text-sm font-medium text-foreground">
            {{ t('settings.appearance.codeHighlight') }}
          </h3>
          <div class="grid gap-3 sm:grid-cols-2">
            <div class="space-y-2">
              <SearchableSelectPopover
                v-model="shikiThemeLightSelection"
                :options="lightShikiThemeOptions"
                :placeholder="t('settings.appearance.shikiThemeLight')"
                :aria-label="t('settings.appearance.shikiThemeLight')"
                :search-placeholder="t('settings.appearance.shikiThemeSearch')"
                :search-aria-label="t('settings.appearance.shikiThemeSearch')"
                :empty-text="t('settings.appearance.shikiThemeEmpty')"
                :show-group-headers="false"
              />
              <!-- NOT pointer-events-none/inert (unlike the mermaid preview):
                   the code sample overflows horizontally and its scrollbar
                   must stay draggable. The content is static highlighted
                   markup — nothing focusable to fence off. -->
              <div
                class="typography-code-preview shiki-preview overflow-hidden"
                :style="codeFontPreviewStyle"
              >
                <!-- eslint-disable vue/no-v-html -->
                <div
                  class="overflow-x-auto"
                  v-html="codeFontPreviewLightHtml"
                />
                <!-- eslint-enable vue/no-v-html -->
              </div>
            </div>
            <div class="space-y-2">
              <SearchableSelectPopover
                v-model="shikiThemeDarkSelection"
                :options="darkShikiThemeOptions"
                :placeholder="t('settings.appearance.shikiThemeDark')"
                :aria-label="t('settings.appearance.shikiThemeDark')"
                :search-placeholder="t('settings.appearance.shikiThemeSearch')"
                :search-aria-label="t('settings.appearance.shikiThemeSearch')"
                :empty-text="t('settings.appearance.shikiThemeEmpty')"
                :show-group-headers="false"
              />
              <div
                class="typography-code-preview shiki-preview overflow-hidden"
                :style="codeFontPreviewStyle"
              >
                <!-- eslint-disable vue/no-v-html -->
                <div
                  class="overflow-x-auto"
                  v-html="codeFontPreviewDarkHtml"
                />
                <!-- eslint-enable vue/no-v-html -->
              </div>
            </div>
          </div>
        </section>

        <section class="space-y-3">
          <div class="flex min-h-[2.25rem] items-center justify-between gap-4">
            <div class="min-w-0">
              <h3 class="text-sm font-medium text-foreground">
                {{ t('settings.appearance.mermaidTheme') }}
              </h3>
            </div>
            <div class="shrink-0">
              <Select
                :model-value="mermaidTheme"
                @update:model-value="(value) => isMermaidTheme(value) && setMermaidTheme(value)"
              >
                <SelectTrigger
                  class="min-w-36"
                >
                  <SelectValue>
                    {{ mermaidThemeLabels[mermaidTheme] }}
                  </SelectValue>
                </SelectTrigger>
                <SelectContent
                  align="end"
                  :align-offset="0"
                >
                  <SelectItem
                    v-for="value in MERMAID_THEMES"
                    :key="value"
                    :value="value"
                  >
                    {{ mermaidThemeLabels[value] }}
                  </SelectItem>
                </SelectContent>
              </Select>
            </div>
          </div>
          <!-- min-h reserves the diagram's height BEFORE mermaid's async SVG
               lands — without it the container starts at 0 and the dialog
               visibly jumps taller a frame later. 25.5rem (408px) is DERIVED
               from a devtools measurement of the rendered dialog, not guessed:
               the whole section measured 611×458; minus the header block
               (title 20 + mt-0.5 2 + description 16 = 38px) and the space-y-3
               gap (12px) leaves 458 − 38 − 12 = 408px for this preview. Valid
               at the dialog's sm:max-w-2xl width — mermaid scales the SVG to
               container width, so if the dialog width or the preview content
               changes, re-measure. -->
          <div class="appearance-mermaid-preview pointer-events-none min-h-[14rem] sm:min-h-[25.5rem]">
            <MarkdownRender
              :content="MERMAID_PREVIEW_CONTENT"
              :is-dark="isDark"
              :typewriter="false"
              :fade="false"
              :mermaid-props="MERMAID_PREVIEW_PROPS"
              custom-id="appearance-mermaid-preview"
            />
          </div>
        </section>
      </DialogBody>
    </DialogPanel>
  </Dialog>

  <MobileTextEditSheet
    v-if="isMobile"
    v-model:open="uiFontSheetOpen"
    :title="t('settings.appearance.uiFontFamily')"
    :model-value="uiFontFamily"
    :placeholder="defaultUiFontFamily"
    monospace
    :cancel-label="t('common.cancel')"
    :save-label="t('common.save')"
    :reset-label="t('settings.keyboard.row.reset')"
    @save="(value) => setUiFontFamily(value)"
  />

  <MobileTextEditSheet
    v-if="isMobile"
    v-model:open="codeFontSheetOpen"
    :title="t('settings.appearance.codeFontFamily')"
    :model-value="codeFontFamily"
    :placeholder="defaultCodeFontFamily"
    monospace
    :cancel-label="t('common.cancel')"
    :save-label="t('common.save')"
    :reset-label="t('settings.keyboard.row.reset')"
    @save="(value) => setCodeFontFamily(value)"
  />

  <!-- Mermaid warm-up: renders the same diagram once, offscreen, as soon as
       this page mounts — so mermaid's heavy dynamic import + first-render
       initialization happen BEFORE the user opens the dialog, not during its
       opening frame (the cause of the visible late-pop). Unmounted permanently
       on first dialog open: by then the module is loaded and the real
       instance takes over. fixed + offscreen (not display:none) because
       mermaid must measure layout to render. -->
  <div
    v-if="mermaidWarmup"
    class="pointer-events-none fixed top-0 -left-[999rem] w-[40rem]"
    aria-hidden="true"
  >
    <MarkdownRender
      :content="MERMAID_PREVIEW_CONTENT"
      :is-dark="isDark"
      :typewriter="false"
      :fade="false"
      :mermaid-props="MERMAID_PREVIEW_PROPS"
      custom-id="appearance-mermaid-warmup"
    />
  </div>
</template>

<script setup lang="ts">
import type { Component } from 'vue'

import {
  ActionCard,
  Dialog,
  DialogBody,
  DialogHeader,
  DialogPanel,
  DialogTitle,
  Input,
  NumberField,
  SegmentedControl,
  type SegmentedItem,
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
  Switch,
} from '@felinic/ui'
import { ChevronDown, ChevronRight, Monitor, Moon, SlidersHorizontal, Sun } from 'lucide-vue-next'
import { storeToRefs } from 'pinia'
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { useI18n } from 'vue-i18n'
import { useNotificationSettings } from '@/store/notification-settings'
import MarkdownRender, { enableMermaid, setCustomComponents } from 'markstream-vue'
import { PageShell, SettingsRow, SettingsSection } from '@felinic/ui'
import { useChatExamplesUi } from '@/components/chat-examples/use-chat-examples-ui'
import MobileTextEditSheet from '@/components/mobile-option-sheet/text-edit-sheet.vue'
import { useIsMobile } from '@/composables/useIsMobile'
import { useShikiHighlighter } from '@/composables/useShikiHighlighter'
import { triggerIosHaptic } from '@/shells/mobile/ios-chat-extensions'
import { LOCALE_OPTIONS, type Locale } from '@/i18n'
import type { BundledTheme } from 'shiki'
import SearchableSelectPopover from '@/components/searchable-select-popover/index.vue'
import type { SearchableSelectOption } from '@/components/searchable-select-popover/index.vue'
import ThemedMermaidBlock from '@/components/themed-mermaid-block/index.vue'
import { colorSchemes, isColorSchemeId, type ColorSchemeId, type ColorSchemeOption } from '@/constants/color-schemes'
import {
  hasMobileSchemaHost,
  resolveCssColorToHex,
  useMobilePageSchema,
} from '@/shells/mobile/schema-page'
import { MERMAID_THEMES, type MermaidTheme, useSettingsStore, type ThemePreference } from '@/store/settings'
import { isMermaidTheme } from '@/store/settings/mermaid'
import { listBundledShikiThemes } from '@/store/settings/shiki-theme'
import { cssCodeFontFamilyStyleValue, DEFAULT_CODE_FONT_SIZE_PX, DEFAULT_UI_FONT_SIZE_PX } from '@/store/settings/typography'

enableMermaid()
setCustomComponents({ mermaid: ThemedMermaidBlock })

const MERMAID_PREVIEW_CONTENT = `\`\`\`mermaid
pie
  title Theme palette
  "Chat" : 38
  "Memory" : 27
  "Tools" : 20
  "Skills" : 15
\`\`\``

// Hide every chrome control on the preview's mermaid block; we want just the
// bare diagram, no header, no toolbar.
const MERMAID_PREVIEW_PROPS = {
  showHeader: false,
  showModeToggle: false,
  showCopyButton: false,
  showExportButton: false,
  showFullscreenButton: false,
  showCollapseButton: false,
  showZoomControls: false,
  enableMermaidInteractions: false,
} as const

const { t } = useI18n()
const isMobile = useIsMobile()

// Marks a control as pressed for exactly as long as a finger is on it. CSS
// :active cannot be used for touch: measured on device, Chrome applies it only
// after a tap has ended and holds it for ~150ms, so a press effect keyed on it
// played after the tap instead of during the press.
const vPressState = {
  mounted(el: HTMLElement) {
    const press = () => el.setAttribute('data-pressed', '')
    const release = () => el.removeAttribute('data-pressed')
    el.addEventListener('pointerdown', press)
    for (const type of ['pointerup', 'pointercancel', 'pointerleave'] as const) el.addEventListener(type, release)
  },
}
const uiFontSheetOpen = ref(false)
const codeFontSheetOpen = ref(false)
type MobileSelectKey = 'theme' | 'colorScheme' | 'language'
const openSelectId = ref<MobileSelectKey | null>(null)
const mockSwitchEnabled = ref(true)

function fireMobileFeedback(style: 'light' | 'selection' = 'selection') {
  if (!mockSwitchEnabled.value) return
  triggerIosHaptic(style)
  if (typeof navigator !== 'undefined' && typeof navigator.vibrate === 'function') {
    navigator.vibrate(style === 'light' ? 10 : 6)
  }
}

function setOpenSelect(key: MobileSelectKey, open: boolean) {
  if (open) {
    openSelectId.value = key
  }
  else if (openSelectId.value === key) {
    openSelectId.value = null
  }
}

const notifications = useNotificationSettings()
const notificationTitle = computed(() =>
  notifications.desktop ? t('notifications.settingsTitle') : t('notifications.browserSettingsTitle'),
)
const notificationDescription = computed(() => {
  if (!notifications.supported) return t('notifications.unsupported')
  if (!notifications.desktop && notifications.permission === 'denied') return t('notifications.denied')
  return t('notifications.settingsDescription')
})
const settingsStore = useSettingsStore()
const { language, theme, colorScheme, uiFontFamily, codeFontFamily, uiFontSizePx, codeFontSizePx, shikiThemeLight, shikiThemeDark, mermaidTheme, defaultUiFontFamily, defaultCodeFontFamily, isDark } = storeToRefs(settingsStore)
const { setLanguage, setTheme, setColorScheme, setUiFontFamily, setCodeFontFamily, setUiFontSizePx, setCodeFontSizePx, setShikiTheme, setMermaidTheme } = settingsStore
const { sidebarEntryHidden } = useChatExamplesUi()

// Code & diagrams dialog visibility. The two preview blocks live in the dialog
// but share this component's script (highlighter instances, draft state), so
// opening/closing is pure visibility — nothing re-initializes.
const advancedOpen = ref(false)

// Offscreen mermaid warm-up (see the template comment). Alive until the first
// dialog open, then dropped for good — the warm render's only job is to pull
// in the mermaid module and pay its init cost ahead of time.
const mermaidWarmup = ref(!hasMobileSchemaHost())
watch(advancedOpen, (open) => {
  if (open) mermaidWarmup.value = false
})

const mermaidThemeLabels = computed<Record<MermaidTheme, string>>(() => ({
  auto: t('settings.appearance.mermaidThemeAuto'),
  default: 'Default',
  dark: 'Dark',
  forest: 'Forest',
  neutral: 'Neutral',
}))

const allShikiThemes = listBundledShikiThemes()
const lightShikiThemeOptions = computed<SearchableSelectOption[]>(() =>
  allShikiThemes
    .filter(theme => theme.type === 'light')
    .map(theme => ({ value: theme.id, label: theme.displayName, keywords: [theme.id] })),
)
const darkShikiThemeOptions = computed<SearchableSelectOption[]>(() =>
  allShikiThemes
    .filter(theme => theme.type === 'dark')
    .map(theme => ({ value: theme.id, label: theme.displayName, keywords: [theme.id] })),
)
const shikiThemeLightSelection = computed<string>({
  get: () => shikiThemeLight.value,
  set: (value) => setShikiTheme('light', value as BundledTheme),
})
const shikiThemeDarkSelection = computed<string>({
  get: () => shikiThemeDark.value,
  set: (value) => setShikiTheme('dark', value as BundledTheme),
})

// colorSchemes is a static, non-empty list, so the fallback always exists.
const currentColorScheme = computed(() =>
  colorSchemes.find(scheme => scheme.id === colorScheme.value) ?? colorSchemes[0]!,
)

function previewSwatches(scheme: ColorSchemeOption) {
  return isDark.value ? scheme.darkSwatches : scheme.swatches
}

const themeItems: SegmentedItem<ThemePreference>[] = [
  { value: 'system' },
  { value: 'light' },
  { value: 'dark' },
]
const themeIcons: Record<ThemePreference, Component> = {
  system: Monitor,
  light: Sun,
  dark: Moon,
}

const currentLanguageLabel = computed(() =>
  LOCALE_OPTIONS.find(opt => opt.value === language.value)?.label ?? language.value,
)

const mobileThemeOptions = computed<Array<{ value: ThemePreference, label: string }>>(() => [
  { value: 'system', label: t('settings.themeSystem') },
  { value: 'light', label: t('settings.themeLight') },
  { value: 'dark', label: t('settings.themeDark') },
])

const currentThemeLabel = computed(() =>
  mobileThemeOptions.value.find(item => item.value === theme.value)?.label ?? theme.value,
)

const uiFontSizePct = computed(() =>
  Math.min(100, Math.max(0, ((uiFontSizePx.value - 12) / (20 - 12)) * 100)),
)

const codeFontSizePct = computed(() =>
  Math.min(100, Math.max(0, ((codeFontSizePx.value - 11) / (20 - 11)) * 100)),
)

function pickMobileLanguage(value: Locale) {
  openSelectId.value = null
  fireMobileFeedback('selection')
  setLanguage(value)
}

function pickMobileColorScheme(value: ColorSchemeId) {
  openSelectId.value = null
  fireMobileFeedback('selection')
  setColorScheme(value)
}

function pickMobileTheme(value: ThemePreference) {
  openSelectId.value = null
  fireMobileFeedback('selection')
  setTheme(value)
}

function toggleMobileExamplesEntry() {
  openSelectId.value = null
  fireMobileFeedback('light')
  sidebarEntryHidden.value = !sidebarEntryHidden.value
}

function toggleMockHapticSwitch() {
  openSelectId.value = null
  mockSwitchEnabled.value = !mockSwitchEnabled.value
  triggerIosHaptic('light')
  if (typeof navigator !== 'undefined' && typeof navigator.vibrate === 'function') {
    navigator.vibrate(10)
  }
}

function toggleMobileNotifications() {
  if (!notifications.supported || notifications.pending) return
  openSelectId.value = null
  fireMobileFeedback('light')
  void notifications.setEnabled(!notifications.active)
}

function onMobileUiFontSlider(event: Event) {
  const next = Number((event.target as HTMLInputElement).value)
  if (!Number.isFinite(next) || next === uiFontSizePx.value) return
  fireMobileFeedback('selection')
  setUiFontSizePx(next)
}

function onMobileCodeFontSlider(event: Event) {
  const next = Number((event.target as HTMLInputElement).value)
  if (!Number.isFinite(next) || next === codeFontSizePx.value) return
  fireMobileFeedback('selection')
  setCodeFontSizePx(next)
}

const uiFontFamilyDraft = ref(uiFontFamily.value)
const codeFontFamilyDraft = ref(codeFontFamily.value)
// Each variant renders in its own highlighter against its picked theme, so
// the two previews always show the chosen light + dark side-by-side regardless
// of the interface mode (mirrors Claude Code's Code-appearance panel).
const codeFontPreviewLight = useShikiHighlighter()
const codeFontPreviewDark = useShikiHighlighter()
const codeFontPreviewCode = `function greet(name: string) {
  return \`Hi, \${name}\`
}`
const codeFontPreviewFallback = `<pre><code>${codeFontPreviewCode}</code></pre>`
const codeFontPreviewLightHtml = computed(() => codeFontPreviewLight.html.value || codeFontPreviewFallback)
const codeFontPreviewDarkHtml = computed(() => codeFontPreviewDark.html.value || codeFontPreviewFallback)
const codeFontPreviewStyle = computed(() => ({
  '--typography-code-preview-font-family': cssCodeFontFamilyStyleValue(codeFontFamilyDraft.value),
  '--typography-code-preview-font-size': `${codeFontSizePx.value}px`,
}))

function renderCodeFontPreview() {
  // Both halves of each preview use the SAME picked theme. The design system's
  // `.dark .shiki span` !important rule forces every span color to var(--shiki-dark)
  // in dark interface mode; pinning both halves means that variable already equals
  // the chosen theme's colors, so the cascade override is a visual no-op and each
  // preview stays true to its picked theme regardless of interface mode.
  const light = shikiThemeLight.value as BundledTheme
  const dark = shikiThemeDark.value as BundledTheme
  void codeFontPreviewLight.highlightLanguage(codeFontPreviewCode, 'typescript', {
    themes: { light, dark: light },
  })
  void codeFontPreviewDark.highlightLanguage(codeFontPreviewCode, 'typescript', {
    themes: { light: dark, dark },
  })
}

let scrollHost: HTMLElement | null = null
function closeOpenSelectOnScroll() {
  if (openSelectId.value !== null) {
    openSelectId.value = null
  }
}

onMounted(() => {
  renderCodeFontPreview()
  scrollHost = document.querySelector<HTMLElement>('[data-settings-content-scroll]')
  scrollHost?.addEventListener('scroll', closeOpenSelectOnScroll, { passive: true })
})

onBeforeUnmount(() => {
  scrollHost?.removeEventListener('scroll', closeOpenSelectOnScroll)
  scrollHost = null
})

watch(uiFontFamily, (value) => { uiFontFamilyDraft.value = value })
watch(codeFontFamily, (value) => { codeFontFamilyDraft.value = value })
watch([shikiThemeLight, shikiThemeDark], () => { renderCodeFontPreview() })

function updateUiFontFamilyDraft(value: string | number) { uiFontFamilyDraft.value = String(value) }
function updateCodeFontFamilyDraft(value: string | number) { codeFontFamilyDraft.value = String(value) }

function commitUiFontFamilyDraft() {
  setUiFontFamily(uiFontFamilyDraft.value)
  uiFontFamilyDraft.value = uiFontFamily.value
}

function commitCodeFontFamilyDraft() {
  setCodeFontFamily(codeFontFamilyDraft.value)
  codeFontFamilyDraft.value = codeFontFamily.value
}

useMobilePageSchema(
  'appearance',
  () => {
    void isDark.value
    const schemeOptions = colorSchemes.map((scheme) => {
      const swatches = previewSwatches(scheme)
      return {
        value: scheme.id,
        label: t(scheme.labelKey),
        subtitle: t(scheme.descriptionKey),
        swatchBg: resolveCssColorToHex(swatches[0] ?? '', isDark.value ? '#1f1f1f' : '#faf9f7'),
        swatchFg: resolveCssColorToHex(swatches[4] ?? '', '#7c3aed'),
      }
    })

    return {
      id: 'appearance',
      title: t('settings.appearance.title'),
      sections: [
        {
          id: 'interface',
          title: t('settings.appearance.interface'),
          footer: t('settings.appearance.interfaceDescription'),
          rows: [
            {
              id: 'language',
              kind: 'select',
              label: t('settings.language'),
              value: language.value,
              options: LOCALE_OPTIONS.map(opt => ({
                value: opt.value,
                label: opt.label,
              })),
            },
            {
              id: 'theme',
              kind: 'segmented',
              label: t('settings.theme'),
              value: theme.value,
              options: [
                { value: 'system', label: t('settings.themeSystem') },
                { value: 'light', label: t('settings.themeLight') },
                { value: 'dark', label: t('settings.themeDark') },
              ],
            },
            {
              id: 'colorScheme',
              kind: 'select',
              label: t('settings.appearance.colorScheme'),
              value: colorScheme.value,
              options: schemeOptions,
            },
            {
              id: 'notifications',
              kind: 'toggle',
              label: notificationTitle.value,
              description: notificationDescription.value,
              value: notifications.active,
              disabled: !notifications.supported || notifications.pending,
            },
          ],
        },
        {
          id: 'typography',
          title: t('settings.appearance.typography'),
          rows: [
            {
              id: 'uiFontSize',
              kind: 'stepper',
              label: t('settings.appearance.uiFontSize'),
              value: uiFontSizePx.value,
              min: 12,
              max: 20,
              step: 1,
              unit: 'px',
            },
            {
              id: 'codeFontSize',
              kind: 'stepper',
              label: t('settings.appearance.codeFontSize'),
              value: codeFontSizePx.value,
              min: 11,
              max: 20,
              step: 1,
              unit: 'px',
            },
            {
              id: 'uiFontFamily',
              kind: 'text',
              label: t('settings.appearance.uiFontFamily'),
              value: uiFontFamily.value,
              placeholder: defaultUiFontFamily.value,
              monospace: true,
              cancelLabel: t('common.cancel'),
              confirmLabel: t('common.save'),
              resetLabel: t('settings.keyboard.row.reset'),
            },
            {
              id: 'codeFontFamily',
              kind: 'text',
              label: t('settings.appearance.codeFontFamily'),
              value: codeFontFamily.value,
              placeholder: defaultCodeFontFamily.value,
              monospace: true,
              cancelLabel: t('common.cancel'),
              confirmLabel: t('common.save'),
              resetLabel: t('settings.keyboard.row.reset'),
            },
          ],
        },
        {
          id: 'advancedSection',
          rows: [
            {
              id: 'advanced',
              kind: 'subpage',
              label: t('settings.appearance.advanced'),
              icon: 'sliders',
              page: {
                id: 'appearance.advanced',
                title: t('settings.appearance.advanced'),
                sections: [
                  {
                    id: 'examples',
                    rows: [
                      {
                        id: 'showExamplesEntry',
                        kind: 'toggle',
                        label: t('settings.appearance.showExamplesEntry'),
                        description: t('settings.appearance.showExamplesEntryDescription'),
                        value: !sidebarEntryHidden.value,
                      },
                    ],
                  },
                  {
                    id: 'codeHighlight',
                    title: t('settings.appearance.codeHighlight'),
                    rows: [
                      {
                        id: 'shikiThemeLight',
                        kind: 'select',
                        label: t('settings.appearance.shikiThemeLight'),
                        description: t('settings.appearance.shikiThemeLightDescription'),
                        value: shikiThemeLight.value,
                        searchPlaceholder: t('settings.appearance.shikiThemeSearch'),
                        emptyText: t('settings.appearance.shikiThemeEmpty'),
                        options: lightShikiThemeOptions.value.map(opt => ({
                          value: opt.value,
                          label: opt.label,
                          keywords: opt.keywords,
                        })),
                      },
                      {
                        id: 'shikiThemeDark',
                        kind: 'select',
                        label: t('settings.appearance.shikiThemeDark'),
                        description: t('settings.appearance.shikiThemeDarkDescription'),
                        value: shikiThemeDark.value,
                        searchPlaceholder: t('settings.appearance.shikiThemeSearch'),
                        emptyText: t('settings.appearance.shikiThemeEmpty'),
                        options: darkShikiThemeOptions.value.map(opt => ({
                          value: opt.value,
                          label: opt.label,
                          keywords: opt.keywords,
                        })),
                      },
                    ],
                  },
                  {
                    id: 'diagrams',
                    title: t('settings.appearance.diagrams'),
                    rows: [
                      {
                        id: 'mermaidTheme',
                        kind: 'select',
                        label: t('settings.appearance.mermaidTheme'),
                        value: mermaidTheme.value,
                        options: MERMAID_THEMES.map(val => ({
                          value: val,
                          label: mermaidThemeLabels.value[val],
                        })),
                      },
                    ],
                  },
                ],
              },
            },
          ],
        },
      ],
    }
  },
  (event) => {
    switch (event.rowId) {
      case 'language':
        if (event.stringValue === 'en' || event.stringValue === 'zh' || event.stringValue === 'ja') {
          setLanguage(event.stringValue as Locale)
        }
        break
      case 'theme':
        if (event.stringValue === 'system' || event.stringValue === 'light' || event.stringValue === 'dark') {
          setTheme(event.stringValue as ThemePreference)
        }
        break
      case 'colorScheme':
        if (event.stringValue && isColorSchemeId(event.stringValue)) {
          setColorScheme(event.stringValue)
        }
        break
      case 'notifications':
        if (typeof event.booleanValue === 'boolean') {
          void notifications.setEnabled(event.booleanValue)
        }
        break
      case 'uiFontSize':
        if (typeof event.numberValue === 'number') {
          setUiFontSizePx(event.numberValue)
        }
        break
      case 'codeFontSize':
        if (typeof event.numberValue === 'number') {
          setCodeFontSizePx(event.numberValue)
        }
        break
      case 'uiFontFamily':
        if (typeof event.stringValue === 'string') {
          setUiFontFamily(event.stringValue)
          uiFontFamilyDraft.value = uiFontFamily.value
        }
        break
      case 'codeFontFamily':
        if (typeof event.stringValue === 'string') {
          setCodeFontFamily(event.stringValue)
          codeFontFamilyDraft.value = codeFontFamily.value
        }
        break
      case 'showExamplesEntry':
        if (typeof event.booleanValue === 'boolean') {
          sidebarEntryHidden.value = !event.booleanValue
        }
        break
      case 'shikiThemeLight':
        if (event.stringValue) {
          setShikiTheme('light', event.stringValue as BundledTheme)
        }
        break
      case 'shikiThemeDark':
        if (event.stringValue) {
          setShikiTheme('dark', event.stringValue as BundledTheme)
        }
        break
      case 'mermaidTheme':
        if (event.stringValue && isMermaidTheme(event.stringValue)) {
          setMermaidTheme(event.stringValue)
        }
        break
    }
  },
)
</script>

<style scoped>
/* Strip markstream-vue's card chrome off the appearance preview so only the
   bare diagram shows — no border, no surface background, no rounding. */
.appearance-mermaid-preview :deep(.mermaid-block-container) {
  border: 0;
  border-radius: 0;
  background: transparent;
}
/* markstream windows tall diagrams into a fixed min-height preview (360px) and
   clips the overflow, which cut off the bottom of the square-ish pie. Raise the
   window so the whole pie (~450px at full width) shows; min-height overrides
   markstream's inline height without fighting its resize transitions. */
.appearance-mermaid-preview :deep(.mermaid-preview-area) {
  background: transparent;
  min-height: 470px;
}

/* The shiki preview keeps the theme's inline background-color on <pre>, so
   the parent typography-code-preview rule's `padding: 0` would crowd the code
   against the corners. Re-add comfortable padding inside the themed box, and
   derive the rounded outline from the theme's own text color (via currentColor)
   so it stays stable across UI mode flips — UI tokens like --color-border
   adapt with light/dark, which we want for page chrome but not for these
   theme previews. Line numbers follow the same idea so they stay legible on
   any chosen theme. */
.shiki-preview :deep(pre) {
  /* width:max-content + min-width:100% makes the themed box grow to the code's
     full length so its background and inset ring paint UNDER the overflowing
     text. Without this the <pre> stays at the overflow-x-auto wrapper's width,
     and scrolling right exposes the page behind the theme color (the box only
     ever painted the first viewport-width of code). */
  width: max-content;
  min-width: 100%;
  padding: 0.5rem 0.75rem;
  border-radius: 0.375rem;
  box-shadow: inset 0 0 0 1px color-mix(in srgb, currentColor 18%, transparent);
}
.shiki-preview :deep(.line::before) {
  color: currentColor;
  opacity: 0.45;
}
</style>
