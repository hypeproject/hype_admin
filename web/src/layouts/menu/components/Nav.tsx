import { Fragment } from 'react'
import { Box, Stack } from '@mantine/core'
import { IconBaseProps } from 'react-icons'
import { AiFillHome } from 'react-icons/ai'
import { BiWorld } from 'react-icons/bi'
import { FaCar, FaMapMarkerAlt, FaTshirt } from 'react-icons/fa'
import { GiPistolGun } from 'react-icons/gi'
import { IoMdCube } from 'react-icons/io'
import { IoSettingsSharp } from 'react-icons/io5'
import { RiHomeGearFill } from 'react-icons/ri'
import { HiSpeakerWave } from 'react-icons/hi2'
import { useAtomValue } from 'jotai'
import { hasPermission, sessionAtom } from '../../../atoms/session'
import { fetchNui } from '../../../utils/fetchNui'
import { useLocales } from '../../../providers/LocaleProvider'
import NavIcon from './NavIcon'

const NAV_GROUPS = ['main', 'admin', 'developer', 'settings'] as const

type NavGroup = (typeof NAV_GROUPS)[number]

interface NavTab {
  /** Sent to the client as the open tab, so it must keep matching `Menu.onTabOpen`. */
  id: string
  to: string
  /** null is an ungated tab. */
  node: string | null
  group: NavGroup
  Icon: React.ComponentType<IconBaseProps>
  tooltipKey: string
}

const NAV_TABS: NavTab[] = [
  { id: 'home', to: '/', node: null, group: 'main', Icon: AiFillHome, tooltipKey: 'ui_home' },
  { id: 'world', to: '/world', node: 'dev.world', group: 'developer', Icon: BiWorld, tooltipKey: 'ui_world' },
  { id: 'interior', to: '/interior', node: 'dev.interior', group: 'developer', Icon: RiHomeGearFill, tooltipKey: 'ui_interior' },
  { id: 'object', to: '/object', node: 'dev.object', group: 'developer', Icon: IoMdCube, tooltipKey: 'ui_object_spawner' },
  { id: 'locations', to: '/locations', node: 'dev.locations', group: 'developer', Icon: FaMapMarkerAlt, tooltipKey: 'ui_locations' },
  { id: 'peds', to: '/ped', node: 'dev.peds', group: 'developer', Icon: FaTshirt, tooltipKey: 'ui_peds' },
  { id: 'vehicles', to: '/vehicle', node: 'dev.vehicles', group: 'developer', Icon: FaCar, tooltipKey: 'ui_vehicles' },
  { id: 'weapons', to: '/weapon', node: 'dev.weapons', group: 'developer', Icon: GiPistolGun, tooltipKey: 'ui_weapons' },
  { id: 'audio', to: '/audio', node: 'dev.audio', group: 'developer', Icon: HiSpeakerWave, tooltipKey: 'ui_audio' },
  { id: 'settings', to: '/settings', node: null, group: 'settings', Icon: IoSettingsSharp, tooltipKey: 'ui_settings' },
]

const Nav: React.FC = () => {
  const { locale } = useLocales()
  const session = useAtomValue(sessionAtom)

  // Empty rather than absent, so the panel does not resize when the session lands.
  if (!session) return <Box className='hype-menu-nav' />

  const granted = NAV_TABS.filter((tab) => tab.node === null || hasPermission(session.permissions, tab.node))

  const groups = NAV_GROUPS
    .map((group) => ({ group, tabs: granted.filter((tab) => tab.group === group) }))
    .filter(({ tabs }) => tabs.length > 0)

  return (
    <Box className='hype-menu-nav'>
      <Stack gap={5}>
        {groups.map(({ group, tabs }, index) => (
          <Fragment key={group}>
            {index > 0 && <Box className='hype-nav-separator' />}
            {tabs.map(({ id, to, Icon, tooltipKey }) => (
              <NavIcon
                key={id}
                tooltip={locale[tooltipKey]}
                Icon={Icon}
                to={to}
                handleClick={() => fetchNui('hype_admin:tabSelected', id)}
              />
            ))}
          </Fragment>
        ))}
      </Stack>
    </Box>
  )
}

export default Nav
