import { ActionIcon, Box, Group, Text, Title, Tooltip } from '@mantine/core'
import { useAtomValue, useSetAtom } from 'jotai'
import { TbLogout } from 'react-icons/tb'
import { menuVisibilityAtom } from '../../../atoms/visibility'
import { sessionAtom } from '../../../atoms/session'
import { Version } from '../../../atoms/version'
import { useNuiEvent } from '../../../hooks/useNuiEvent'
import { fetchNui } from '../../../utils/fetchNui'
import { useLocales } from '../../../providers/LocaleProvider'
import { useExitListener } from '../../../hooks/useExitListener'

const HeaderGroup: React.FC<{data: Version}> = ({ data }) => {
  const { locale } = useLocales()
  const setVisible = useSetAtom(menuVisibilityAtom)
  const session = useAtomValue(sessionAtom)

  useNuiEvent('setMenuVisible', () => setVisible(true))
  useExitListener(setVisible)

  return (
    <Box className='hype-menu-header'>
      <Group h='100%' px={20} justify='space-between' align='center' wrap='nowrap'>
        <Group gap={8} align='baseline' wrap='nowrap'>
          <Tooltip label={locale.ui_credit} position='bottom-start' transitionProps={{ transition: 'scale-y' }}>
            <Title order={3} lh={1}>Hype Admin</Title>
          </Tooltip>
          <Text fz={14} fw={600} lh={1} c='blue.4'>{data.currentVersion}</Text>
          {session && <Text fz={12} lh={1} c='dimmed'>{session.rank.label}</Text>}
        </Group>
        <Group gap={4} wrap='nowrap'>
          <Tooltip label={locale.ui_exit} position='bottom' transitionProps={{ transition: 'scale-y' }}>
            <ActionIcon
              variant='subtle'
              color='red.4'
              style={{ width: '40px', height: '40px' }}
              onClick={() => {
                setVisible(false)
                fetchNui('hype_admin:exit')}
              }
            >
              <TbLogout fontSize={24} />
            </ActionIcon>
          </Tooltip>
        </Group>
      </Group>
    </Box>
  )
}

export default HeaderGroup
