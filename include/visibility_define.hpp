#pragma once
#ifndef _VISIBILITY_DEFINE_HPP_
#define _VISIBILITY_DEFINE_HPP_
#ifdef _WIN32
    #define DLL_EXPORT __declspec(dllexport)
#else
    #ifdef __GNUC__
        #define DLL_EXPORT __attribute__((visibility("default")))
    #endif
#endif
#endif
