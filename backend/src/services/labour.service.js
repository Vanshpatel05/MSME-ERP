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

const getLabours = async () => {
return Labour.find().sort({
name: 1,
createdAt: -1,
});
};

const getLabourById = async (labourId) => {
if (!labourId) {
throw new Error("Labour ID is required");
}

const labour = await Labour.findById(labourId);

if (!labour) {
throw new Error("Labour not found");
}

return labour;
};

const getLaboursByBranch = async (branchId) => {
if (!branchId) {
throw new Error("Branch ID is required");
}

const branch = await Branch.findById(branchId);

if (!branch) {
throw new Error("Branch not found");
}

return Labour.find({
branchId,
}).sort({
name: 1,
createdAt: -1,
});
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
