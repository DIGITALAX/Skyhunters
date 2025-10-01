import { AppContext } from "@/app/lib/Providers";
import { getRoles } from "@/app/lib/subgraph/queries/getRoles";
import { useContext, useEffect, useState } from "react";
import { useAccount } from "wagmi";

const useRole = () => {
  const context = useContext(AppContext);
  const { address } = useAccount();
  const [roleLoading, setRoleLoading] = useState<boolean>(false);

  const getRole = async () => {
    if (!address) return;
    setRoleLoading(true);
    try {
      const data = await getRoles(address);
      context?.setRoles(data?.data?.roles?.[0]);
    } catch (err: any) {
      console.error(err.message);
    }
    setRoleLoading(false);
  };

  useEffect(() => {
    if (address && !context?.roles) {
      getRole();
    }
  }, [address]);

  return { roleLoading };
};

export default useRole;
