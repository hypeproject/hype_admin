import { Box, Stack } from '@mantine/core'
import { AiFillHome } from 'react-icons/ai'
import { BiWorld } from 'react-icons/bi'
import { FaCar, FaMapMarkerAlt, FaTshirt } from 'react-icons/fa'
import { GiPistolGun } from 'react-icons/gi'
import { IoMdCube } from 'react-icons/io'
import { IoSettingsSharp } from 'react-icons/io5'
import { RiHomeGearFill } from 'react-icons/ri'
import { HiSpeakerWave } from 'react-icons/hi2'
import { fetchNui } from '../../../utils/fetchNui'
import { useLocales } from '../../../providers/LocaleProvider'
import NavIcon from './NavIcon'

const Nav: React.FC = () => {
  const { locale } = useLocales()

  return (
    <Box className='dolu-menu-nav'>
      <Stack justify='center' gap={5}>
        <NavIcon color='blue.4' tooltip={locale.ui_home} Icon={AiFillHome} to='/' handleClick={() => fetchNui('hype_admin:tabSelected', 'home')} />
        <NavIcon color='blue.4' tooltip={locale.ui_world} Icon={BiWorld} to='/world' handleClick={() => fetchNui('hype_admin:tabSelected', 'world')} />
        <NavIcon color='blue.4' tooltip={locale.ui_interior} Icon={RiHomeGearFill} to='/interior'  handleClick={() => fetchNui('hype_admin:tabSelected', 'interior')}/>
        <NavIcon color='blue.4' tooltip={locale.ui_object_spawner} Icon={IoMdCube} to='/object'  handleClick={() => fetchNui('hype_admin:tabSelected', 'object')}/>
        <NavIcon color='blue.4' tooltip={locale.ui_locations} Icon={FaMapMarkerAlt} to='/locations'  handleClick={() => fetchNui('hype_admin:tabSelected', 'locations')}/>
        <NavIcon color='blue.4' tooltip={locale.ui_peds} Icon={FaTshirt} to='/ped'  handleClick={() => {fetchNui('hype_admin:tabSelected', 'peds')}}/>
        <NavIcon color='blue.4' tooltip={locale.ui_vehicles} Icon={FaCar} to='/vehicle'  handleClick={() => fetchNui('hype_admin:tabSelected', 'vehicles')}/>
        <NavIcon color='blue.4' tooltip={locale.ui_weapons} Icon={GiPistolGun} to='/weapon'  handleClick={() => fetchNui('hype_admin:tabSelected', 'weapons')}/>
        <NavIcon color='blue.4' tooltip={locale.ui_audio} Icon={HiSpeakerWave} to='/audio'  handleClick={() => fetchNui('hype_admin:tabSelected', 'audio')}/>
        <NavIcon color='blue.4' tooltip={locale.ui_settings} Icon={IoSettingsSharp} to='/settings'  handleClick={() => fetchNui('hype_admin:tabSelected', 'settings')}/>
      </Stack>
    </Box>
  )
}

export default Nav
