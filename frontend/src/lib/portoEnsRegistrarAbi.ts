export const portoEnsRegistrarAbi = [
  {
    type: 'function',
    name: 'register',
    stateMutability: 'nonpayable',
    inputs: [
      { name: 'parent_node', type: 'bytes32' },
      { name: 'label', type: 'string' },
    ],
    outputs: [],
  },
] as const
