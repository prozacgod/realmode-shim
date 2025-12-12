#include <efi.h>
#include <efilib.h>

// Symbols from the embedded Stage 1 binary
extern uint8_t _binary_stage1_32_protected_bin_start[];
extern uint8_t _binary_stage1_32_protected_bin_end[];

// Symbols from the embedded Trampoline binary
extern uint8_t _binary_uefi_entry_bin_start[];
extern uint8_t _binary_uefi_entry_bin_end[];

// Function pointer type for the trampoline
typedef void (*TrampolineFunc)(void);

EFI_STATUS
EFIAPI
efi_main (EFI_HANDLE ImageHandle, EFI_SYSTEM_TABLE *SystemTable)
{
    EFI_STATUS Status;
    
    InitializeLib(ImageHandle, SystemTable);
    
    // Set Text Mode 0 (80x25)
    // This helps ensure the video hardware is in a state compatible with legacy VGA
    Status = uefi_call_wrapper(SystemTable->ConOut->SetMode, 2, SystemTable->ConOut, 0);
    if (EFI_ERROR(Status)) {
        Print(L"Warning: Failed to set text mode 0: %r\n", Status);
    }

    // Clear screen
    SystemTable->ConOut->ClearScreen(SystemTable->ConOut);
    
    Print(L"UEFI Loader Starting...\n");

    // Calculate sizes
    UINTN stage1_size = (UINTN)(_binary_stage1_32_protected_bin_end - _binary_stage1_32_protected_bin_start);
    UINTN trampoline_size = (UINTN)(_binary_uefi_entry_bin_end - _binary_uefi_entry_bin_start);
    
    // Allocate legacy memory at 0x1000 (Trampoline) and 0x3000 (Stage 1 + Stack)
    // We'll allocate a contiguous block from 0x1000 to 0x10000 (64KB)
    EFI_PHYSICAL_ADDRESS legacy_memory = 0x1000;
    UINTN pages = 16; // 64KB

    Status = uefi_call_wrapper(SystemTable->BootServices->AllocatePages, 4,
        AllocateAddress, EfiLoaderData, pages, &legacy_memory);

    if (EFI_ERROR(Status)) {
        Print(L"Failed to allocate legacy memory at 0x1000: %r\n", Status);
        while(1);
        return Status;
    }

    Print(L"Allocated legacy memory at 0x1000\n");

    // Copy Trampoline to 0x1000
    CopyMem((void*)0x1000, _binary_uefi_entry_bin_start, trampoline_size);
    Print(L"Copied Trampoline to 0x1000\n");

    // Copy Stage 1 to 0x3200
    CopyMem((void*)0x3200, _binary_stage1_32_protected_bin_start, stage1_size);
    Print(L"Copied Stage 1 to 0x3200\n");

    Print(L"Jumping to Trampoline at 0x1000...\n");

    // Get Memory Map and Exit Boot Services
    UINTN MemoryMapSize = 0;
    EFI_MEMORY_DESCRIPTOR *MemoryMap = NULL;
    UINTN MapKey;
    UINTN DescriptorSize;
    UINT32 DescriptorVersion;

    // Get size
    uefi_call_wrapper(SystemTable->BootServices->GetMemoryMap, 5,
        &MemoryMapSize, MemoryMap, &MapKey, &DescriptorSize, &DescriptorVersion);

    // Allocate buffer
    MemoryMapSize += 2 * DescriptorSize;
    Status = uefi_call_wrapper(SystemTable->BootServices->AllocatePool, 3,
        EfiLoaderData, MemoryMapSize, (void**)&MemoryMap);
    
    if (EFI_ERROR(Status)) {
        Print(L"Failed to allocate memory map buffer: %r\n", Status);
        while(1);
    }

    // Get map
    Status = uefi_call_wrapper(SystemTable->BootServices->GetMemoryMap, 5,
        &MemoryMapSize, MemoryMap, &MapKey, &DescriptorSize, &DescriptorVersion);

    if (EFI_ERROR(Status)) {
        Print(L"Failed to get memory map: %r\n", Status);
        while(1);
    }

    // Exit Boot Services
    Status = uefi_call_wrapper(SystemTable->BootServices->ExitBootServices, 2, ImageHandle, MapKey);
    
    if (EFI_ERROR(Status)) {
        // Retry logic is usually needed here as map key might change
        while(1);
    }

    // === TRANSITION TO ASSEMBLY TRAMPOLINE ===
    // Call the function at 0x1000
    TrampolineFunc trampoline = (TrampolineFunc)0x1000;
    trampoline();

    // Should never get here
    while(1);
    
    return EFI_SUCCESS;
}