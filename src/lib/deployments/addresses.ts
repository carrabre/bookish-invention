export type DeploymentAddresses = {
  chainId: number;
  xUSD: `0x${string}`;
  CoreVault: `0x${string}`;
  StXUSD: `0x${string}`;
  Staking: `0x${string}`;
  timestamp?: number;
  txSender?: `0x${string}`;
};

// Using dynamic import ensures it works in both node and browser for static files under src/lib/deployments.
export async function loadDeployment(chainId: number): Promise<DeploymentAddresses | null> {
  try {
    const mod = await import(`./${chainId}.json`);
    return mod as unknown as DeploymentAddresses;
  } catch {
    try {
      const mod = await import(`./default.json`);
      return mod as unknown as DeploymentAddresses;
    } catch {
      return null;
    }
  }
}

export function requireDeploymentSync(chainId: number): DeploymentAddresses {
  // eslint-disable-next-line @typescript-eslint/no-var-requires
  try {
    // eslint-disable-next-line @typescript-eslint/no-var-requires
    const data = require(`./${chainId}.json`);
    return data as DeploymentAddresses;
  } catch {
    // eslint-disable-next-line @typescript-eslint/no-var-requires
    const data = require(`./default.json`);
    return data as DeploymentAddresses;
  }
} 