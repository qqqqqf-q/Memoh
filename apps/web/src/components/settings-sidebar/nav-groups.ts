import type { Component } from 'vue'
import { ComputerIcon, ShortcutIcon } from '@memohai/icon/ui'
import {
  Blocks,
  Box,
  CircleUserRound,
  Gauge,
  Info,
  MousePointer2,
  UsersRound,
} from 'lucide-vue-next'
import AppearanceIcon from './appearance-icon.vue'

export type SettingsNavIconKey =
  | 'bots'
  | 'providers'
  | 'runtimes'
  | 'supermarket'
  | 'people'
  | 'usage'
  | 'profile'
  | 'appearance'
  | 'keyboard'
  | 'about'

export interface SettingsNavItemSpec {
  title: string
  name: SettingsNavIconKey
  icon: Component
  iconKey: SettingsNavIconKey
  flipX?: boolean
  adminOnly?: boolean
}

export interface SettingsNavGroupSpec {
  key: string
  label?: string
  items: SettingsNavItemSpec[]
}

export function buildSettingsNavGroups(
  t: (key: string) => string,
  role: string | undefined,
  excludeItems: string[] = [],
): SettingsNavGroupSpec[] {
  const isAdmin = role === 'admin'
  const filterItems = (items: SettingsNavItemSpec[]) =>
    items.filter((item) => {
      if (item.adminOnly && !isAdmin) return false
      return excludeItems.length === 0 || !excludeItems.includes(item.name)
    })

  const groups: SettingsNavGroupSpec[] = [
    {
      key: 'workspace',
      items: [
        { title: t('sidebar.bots'), name: 'bots', icon: MousePointer2, iconKey: 'bots', flipX: true },
        { title: t('sidebar.providers'), name: 'providers', icon: Box, iconKey: 'providers' },
        { title: t('sidebar.runtimes'), name: 'runtimes', icon: ComputerIcon, iconKey: 'runtimes' },
        { title: t('sidebar.supermarket'), name: 'supermarket', icon: Blocks, iconKey: 'supermarket' },
      ],
    },
    {
      key: 'team',
      label: t('sidebar.group.team'),
      items: [
        { title: t('sidebar.people'), name: 'people', icon: UsersRound, iconKey: 'people', adminOnly: true },
        { title: t('sidebar.usage'), name: 'usage', icon: Gauge, iconKey: 'usage' },
      ],
    },
    {
      key: 'personal',
      label: t('sidebar.group.personal'),
      items: [
        { title: t('sidebar.profile'), name: 'profile', icon: CircleUserRound, iconKey: 'profile' },
        { title: t('sidebar.appearance'), name: 'appearance', icon: AppearanceIcon, iconKey: 'appearance' },
        { title: t('sidebar.keyboard'), name: 'keyboard', icon: ShortcutIcon, iconKey: 'keyboard' },
        { title: t('sidebar.about'), name: 'about', icon: Info, iconKey: 'about' },
      ],
    },
  ]

  return groups
    .map(group => ({ ...group, items: filterItems(group.items) }))
    .filter(group => group.items.length > 0)
}
