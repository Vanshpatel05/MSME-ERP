const mongoose = require("mongoose");

const Labour = require("../models/labour.model");
const Branch = require("../models/branch.model");
const LabourTransaction = require("../models/labourTransaction.model");

const createLabour = async (labourData) => {
if (!labourData) {
throw new Error("Labour data is required");
}

if (!labourData.branchId) {
throw new Error("Branch is required");
}

if (!labourData.name || !labourData.name.trim()) {
throw new Error("Labour name is required");
}

if (!labourData.labourType || !labourData.labourType.trim()) {
throw new Error("Labour type is required");
}

if (labourData.dailyRate !== undefined) {
if (Number(labourData.dailyRate) < 0) {
throw new Error("Daily rate cannot be negative");
}
}

const branch = await Branch.findById(labourData.branchId);

if (!branch) {
throw new Error("Branch not found");
}

const labour = await Labour.create({
...labourData,
name: labourData.name.trim(),
labourType: labourData.labourType.trim(),
});

return labour;
};

const enrichLabourBalances = async (labours) => {
  if (!labours || labours.length === 0) return [];

  const labourIds = labours.map((l) => l._id);

  const txAgg = await LabourTransaction.aggregate([
    {
      $match: {
        labourId: { $in: labourIds },
      },
    },
    {
      $group: {
        _id: {
          labourId: "$labourId",
          type: { $toLower: { $ifNull: ["$transactionType", "earning"] } },
        },
        total: { $sum: "$amount" },
      },
    },
  ]);

  const earningsMap = new Map();
  const withdrawalsMap = new Map();

  for (const row of txAgg) {
    const lId = row._id.labourId.toString();
    const rawTotal = row.total;
    const amt = Number(
      typeof rawTotal === "object" && rawTotal !== null && typeof rawTotal.toString === "function"
        ? rawTotal.toString()
        : (rawTotal || 0)
    );
    const t = row._id.type;
    if (
      t === "earning" ||
      t === "credit" ||
      t === "wage" ||
      t === "billed"
    ) {
      earningsMap.set(lId, (earningsMap.get(lId) || 0) + amt);
    } else if (
      t === "withdrawal" ||
      t === "payout" ||
      t === "debit" ||
      t === "cash" ||
      t === "paid"
    ) {
      withdrawalsMap.set(lId, (withdrawalsMap.get(lId) || 0) + amt);
    }
  }

  return labours.map((l) => {
    const lId = l._id.toString();
    const earned = earningsMap.get(lId) || 0;
    const withdrawn = withdrawalsMap.get(lId) || 0;
    const balance = Math.round((earned - withdrawn) * 100) / 100;

    const doc = l.toObject ? l.toObject() : { ...l };
    doc.totalEarned = earned;
    doc.totalWithdrawn = withdrawn;
    doc.currentBalance = balance;
    return doc;
  });
};

const getLabours = async () => {
  const labours = await Labour.find()
    .populate("branchId", "name code")
    .sort({
      name: 1,
      createdAt: -1,
    });
  return await enrichLabourBalances(labours);
};

const getLabourById = async (labourId) => {
  if (!labourId) {
    throw new Error("Labour ID is required");
  }

  const labour = await Labour.findById(labourId)
    .populate("branchId", "name code");

  if (!labour) {
    throw new Error("Labour not found");
  }

  const enriched = await enrichLabourBalances([labour]);
  return enriched[0];
};

const getLaboursByBranch = async (branchId) => {
  if (!branchId) {
    throw new Error("Branch ID is required");
  }

  const branch = await Branch.findById(branchId);

  if (!branch) {
    throw new Error("Branch not found");
  }

  const labours = await Labour.find({
    branchId,
  })
    .populate("branchId", "name code")
    .sort({
      name: 1,
      createdAt: -1,
    });
  return await enrichLabourBalances(labours);
};

const updateLabour = async (labourId, labourData) => {
if (!labourId) {
throw new Error("Labour ID is required");
}

if (!labourData) {
throw new Error("Labour data is required");
}

const existingLabour = await Labour.findById(labourId);

if (!existingLabour) {
throw new Error("Labour not found");
}

if (
labourData.name !== undefined &&
(!labourData.name || !labourData.name.trim())
) {
throw new Error("Labour name cannot be empty");
}

if (
labourData.labourType !== undefined &&
(!labourData.labourType ||
!labourData.labourType.trim())
) {
throw new Error("Labour type cannot be empty");
}

if (
labourData.dailyRate !== undefined &&
Number(labourData.dailyRate) < 0
) {
throw new Error("Daily rate cannot be negative");
}

if (labourData.branchId) {
const branch = await Branch.findById(
labourData.branchId
);

```
if (!branch) {
  throw new Error("Branch not found");
}
```

}

const updateData = {
...labourData,
};

if (updateData.name !== undefined) {
updateData.name = updateData.name.trim();
}

if (updateData.labourType !== undefined) {
updateData.labourType =
updateData.labourType.trim();
}

return Labour.findByIdAndUpdate(
labourId,
updateData,
{
new: true,
runValidators: true,
}
);
};

const deleteLabour = async (labourId) => {
if (!labourId) {
throw new Error("Labour ID is required");
}

const labour = await Labour.findById(labourId);

if (!labour) {
throw new Error("Labour not found");
}

const transactionCount =
await LabourTransaction.countDocuments({
labourId,
});

if (transactionCount > 0) {
throw new Error(
"Labour cannot be deleted because transaction history exists"
);
}

await Labour.findByIdAndDelete(labourId);

return {
message: "Labour deleted successfully",
};
};

module.exports = {
createLabour,
getLabours,
getLabourById,
getLaboursByBranch,
updateLabour,
deleteLabour,
};
