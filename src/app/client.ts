import { createThirdwebClient, type ThirdwebClient } from "thirdweb";

export const thirdwebClientEnvVarName = "NEXT_PUBLIC_TEMPLATE_CLIENT_ID";
export const thirdwebClientId =
  process.env.NEXT_PUBLIC_TEMPLATE_CLIENT_ID?.trim() || null;
export const hasThirdwebClientId = thirdwebClientId !== null;
export const missingThirdwebClientIdMessage =
  `Add ${thirdwebClientEnvVarName} to .env.local to enable thirdweb auth.`;

export const client: ThirdwebClient | null = thirdwebClientId
  ? createThirdwebClient({ clientId: thirdwebClientId })
  : null;
