import { useMemo, useState } from 'react'
import type { ChangeEvent, FormEvent } from 'react'
import { BaseError, isAddress, isHex, namehash } from 'viem'
import {
  useAccount,
  useConnect,
  useDisconnect,
  useWaitForTransactionReceipt,
  useWriteContract,
} from 'wagmi'
import './App.css'
import { portoEnsRegistrarAbi } from './lib/portoEnsRegistrarAbi'
import { useTheme } from './lib/useTheme'

const DEFAULT_NAME_MAX = 32
const DEFAULT_REGISTRAR_ADDRESS = '0x8fE6f167CB5D5427f701e220f3909a12C378bc94' as const
const DEFAULT_PARENT_NAME = 'otrop.eth'

function App() {
  const { address } = useAccount()
  const {
    connectors,
    connect,
    status: connectStatus,
    error: connectError,
  } = useConnect()
  const { disconnect } = useDisconnect()

  const envRegistrarAddress = import.meta.env.VITE_REGISTRAR_ADDRESS
  const envParentNode = import.meta.env.VITE_DEFAULT_PARENT_NODE ?? ''
  const envParentName = import.meta.env.VITE_DEFAULT_PARENT_NAME ?? ''
  const parentName = envParentName.trim() || DEFAULT_PARENT_NAME

  const registrarAddress = (envRegistrarAddress?.trim() || DEFAULT_REGISTRAR_ADDRESS) as string
  const [name, setName] = useState('')
  const [formError, setFormError] = useState<string | null>(null)
  const [txError, setTxError] = useState<string | null>(null)
  const { theme, toggleTheme } = useTheme()

  const { parentNode, namehashError } = useMemo(() => {
    const trimmedParentNode = envParentNode.trim()

    if (trimmedParentNode) {
      if (
        !isHex(trimmedParentNode, { strict: true }) ||
        trimmedParentNode.length !== 66
      ) {
        return {
          parentNode: '' as `0x${string}`,
          namehashError:
            'Parent node namehash must be a 32-byte hex string (prefixed with 0x).',
        }
      }

      return {
        parentNode: trimmedParentNode as `0x${string}`,
        namehashError: null,
      }
    }

    try {
      const hashed = namehash(parentName)
      return {
        parentNode: hashed as `0x${string}`,
        namehashError: null,
      }
    } catch (error) {
      console.warn('Failed to compute namehash for configured parent domain', error)
      return {
        parentNode: '' as `0x${string}`,
        namehashError:
          'Unable to compute namehash for the configured parent domain.',
      }
    }
  }, [envParentNode, parentName])

  const domainPreview = `${(name.trim() || '___')}.${parentName}`

  const {
    data: txHash,
    isPending: isWriting,
    reset: resetWrite,
    error: writeError,
    writeContractAsync,
  } = useWriteContract()

  const {
    data: receipt,
    isLoading: isConfirming,
    isSuccess: isConfirmed,
    error: receiptError,
  } = useWaitForTransactionReceipt({
    hash: txHash,
  })

  const isSubmitDisabled = useMemo(() => {
    if (!address) return true
    return isWriting || isConfirming
  }, [address, isWriting, isConfirming])

  const handleNameChange = (event: ChangeEvent<HTMLInputElement>) => {
    setName(event.target.value)
  }

  const handleSubmit = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault()
    setFormError(null)
    setTxError(null)

    if (!address) {
      setFormError('Connect a wallet before submitting.')
      return
    }

    if (!registrarAddress || !isAddress(registrarAddress)) {
      setFormError('Configured registrar contract address is invalid.')
      return
    }

    if (namehashError) {
      setFormError(namehashError)
      return
    }

    if (!parentNode) {
      setFormError('Parent node namehash is not available.')
      return
    }

    if (!name.trim()) {
      setFormError('Name is required.')
      return
    }

    if (name.length > DEFAULT_NAME_MAX) {
      setFormError(`Name must be ${DEFAULT_NAME_MAX} characters or fewer.`)
      return
    }

    try {
      resetWrite()
      await writeContractAsync({
        abi: portoEnsRegistrarAbi,
        address: registrarAddress as `0x${string}`,
        functionName: 'register',
        args: [parentNode as `0x${string}`, name.trim()],
      })
    } catch (error) {
      if (error instanceof BaseError) {
        setTxError(error.shortMessage ?? error.message)
      } else if (error instanceof Error) {
        setTxError(error.message)
      } else {
        setTxError('Transaction failed. Check console for details.')
      }
    }
  }

  const displayError = useMemo(() => {
    if (formError) return formError
    if (txError) return txError
    if (writeError) return writeError.message
    if (namehashError) return namehashError
    if (receiptError) return receiptError.message
    if (connectError && !address)
      return (connectError as BaseError)?.shortMessage ?? connectError.message
    return null
  }, [
    address,
    formError,
    txError,
    writeError,
    namehashError,
    receiptError,
    connectError,
  ])

  const themeToggleAriaLabel =
    theme === 'dark' ? 'Switch to light mode' : 'Switch to dark mode'

  return (
    <div className="app">
      <header className="header">
        <div className="header-top">
          <h1>Porto ENS Registrar</h1>
          <button
            type="button"
            className="theme-toggle"
            onClick={toggleTheme}
            aria-pressed={theme === 'dark'}
            aria-label={themeToggleAriaLabel}
            title={themeToggleAriaLabel}
          >
            <span aria-hidden="true">{theme === 'dark' ? '☀️' : '🌙'}</span>
          </button>
        </div>

        <div className="wallet">
          {address ? (
            <>
              <span className="address">Connected: {address}</span>
              <button type="button" onClick={() => disconnect()}>
                Disconnect
              </button>
            </>
          ) : (
            <div className="connectors">
              {connectors.length > 0 ? (
                connectors.map((connector) => (
                  <button
                    key={connector.uid}
                    type="button"
                    onClick={() => connect({ connector })}
                    disabled={
                      connectStatus === 'pending' || connector.ready === false
                    }
                  >
                    {connector.name}
                  </button>
                ))
              ) : (
                <span className="status error">
                  No browser wallets detected. Install MetaMask or Coinbase Wallet.
                </span>
              )}
            </div>
          )}
        </div>
      </header>

      <main>
        <form className="card" onSubmit={handleSubmit}>
          <label className="field">
            <span>Name</span>
            <input
              type="text"
              value={name}
              onChange={handleNameChange}
              maxLength={DEFAULT_NAME_MAX}
              placeholder="eg. alice"
              autoComplete="off"
            />
          </label>

          <p className="domain-preview" aria-live="polite">
            Registering: <strong>{domainPreview}</strong>
          </p>

          <p className="registration-note">
            Registration succeeds only with the Porto wallet. Other
            connectors stay visible so you can verify the restriction yourself.
          </p>

          <button type="submit" disabled={isSubmitDisabled}>
            {isWriting
              ? 'Awaiting signature...'
              : isConfirming
                ? 'Confirming transaction...'
                : 'Register'}
          </button>

          {txHash ? (
            <p className="status">
              Submitted transaction hash:{' '}
              <a
                href={`https://etherscan.io/tx/${txHash}`}
                target="_blank"
                rel="noopener noreferrer"
              >
                {txHash}
              </a>
            </p>
          ) : null}

          {isConfirmed ? (
            <p className="status success">
              Registration confirmed in block{' '}
              {receipt?.blockNumber ? receipt.blockNumber.toString() : 'unknown'}
            </p>
          ) : null}

          {displayError ? <p className="status error">{displayError}</p> : null}
        </form>

      </main>
    </div>
  )
}

export default App
