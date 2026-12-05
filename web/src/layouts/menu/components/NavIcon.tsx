import { ActionIcon, Tooltip } from '@mantine/core'
import type { FloatingPosition } from '@mantine/core'
import { IconBaseProps } from 'react-icons'
import { Link, useLocation } from 'react-router-dom'

interface Props {
  tooltip: string
  to: string
  Icon: React.ComponentType<IconBaseProps>
  color?: string
  handleClick?: () => void
  toolTipPosition?: FloatingPosition
}

const NavIcon: React.FC<Props> = ({
  tooltip,
  Icon,
  to,
  handleClick,
  color = 'blue.4',
  toolTipPosition = 'right',
}) => {
  const location = useLocation()
  const isActive = location.pathname === to

  return (
    <Tooltip label={tooltip} position={toolTipPosition}>
      <ActionIcon
        onClick={handleClick}
        size='md'
        component={Link}
        to={to}
        color={color}
        className={`hype-nav-icon${isActive ? '' : ' hype-nav-icon-inactive'}`}
        variant={isActive ? 'light' : 'transparent'}
      >
        <Icon fontSize={24} />
      </ActionIcon>
    </Tooltip>
  )
}

export default NavIcon
