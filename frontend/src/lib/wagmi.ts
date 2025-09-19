import { porto } from 'porto/wagmi'
import { http, createConfig } from 'wagmi'
import { mainnet, sepolia } from 'wagmi/chains'
import { coinbaseWallet, injected } from 'wagmi/connectors'

export const wagmiConfig = createConfig({
  chains: [mainnet, sepolia],
  transports: {
    [mainnet.id]: http(),
    [sepolia.id]: http(),
  },
  connectors: [
    porto(),
    injected({ target: 'metaMask', shimDisconnect: false }),
    coinbaseWallet({ appName: 'Porto ENS Registrar' }),
  ],
})
