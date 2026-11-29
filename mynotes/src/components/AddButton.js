
import React from 'react'
import { Link } from 'react-router-dom'
import { ReactComponent as Addicon } from '../assets/add.svg'

const AddButton = () => {
  return (
    <div className='floating-button'>
      <Link
        to='note/new/'
        aria-label='Create a new note'
        title='Create a new note'
      >
        <Addicon />
        <span>New Note</span>
      </Link>
    </div>
  )
}

export default AddButton
