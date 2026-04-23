import { missingThirdwebClientIdMessage, thirdwebClientEnvVarName } from "@/app/client";

type MissingClientIdNoticeProps = {
  className?: string;
};

export default function MissingClientIdNotice({
  className = "",
}: MissingClientIdNoticeProps) {
  return (
    <div
      className={`rounded-xl border border-amber-500/30 bg-amber-500/10 p-4 text-left text-sm text-amber-50 ${className}`.trim()}
    >
      <p className="font-semibold">Local auth setup required</p>
      <p className="mt-2 text-amber-100/90">{missingThirdwebClientIdMessage}</p>
      <p className="mt-3 font-mono text-xs text-amber-100/80">
        {thirdwebClientEnvVarName}=your_thirdweb_client_id
      </p>
    </div>
  );
}
